#ifndef IVL_struct_part_H
#define IVL_struct_part_H
/*
 * Copyright (c) 2026 Andreas Bergmann <github@whollyfreakin.gs>
 *
 *    This source code is free software; you can redistribute it
 *    and/or modify it in source code form under the terms of the GNU
 *    General Public License as published by the Free Software
 *    Foundation; either version 2 of the License, or (at your option)
 *    any later version.
 *
 *    This program is distributed in the hope that it will be useful,
 *    but WITHOUT ANY WARRANTY; without even the implied warranty of
 *    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *    GNU General Public License for more details.
 *
 *    You should have received a copy of the GNU General Public License
 *    along with this program; if not, write to the Free Software
 *    Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA 02110-1301, USA.
 */

# include  "netlist.h"
# include  "pform_types.h"
# include  <vector>

class netstruct_t;
class netuarray_t;
class PExpr;

/*
 * This is the part that a member path such as "a.b[i].c[3:0]" selects from a
 * value of an unpacked struct type. The value of the struct is stored as one
 * vector, so the part is a slice of that vector. An index that is not constant
 * must not reach beyond the member that it selects from, so each of these is
 * kept as a separate select.
 */
struct struct_part_t {
      struct select_t {
	      // The indexed member (or element of it), as an offset into
	      // the value that the previous select gives, and a width.
	    long off;
	    unsigned long value_wid;
	      // The canonical index of the first selected element, the
	      // width of the elements and the number of selected elements.
	    NetExpr::Ptr index;
	    unsigned long stride;
	    unsigned long count;
      };

      std::vector<select_t> selects;

	// The offset of the part into the value of the last select.
      long off = 0;
      unsigned long wid = 0;

	// The type of the selected member or element. If whole is false,
	// then the part is a number of bits or elements of this type.
      ivl_type_t type = nullptr;
      bool whole = true;

	// This is true if a constant index is undefined or out of range, so
	// that nothing is selected.
      bool undefined = false;
};

/*
 * Some selects need the value of an index more than once, but the expression
 * of the index can have side effects. While a statement is elaborated by the
 * owner of such an object, the value can be assigned to a temporary variable
 * that is set before the statement is executed.
 */
class statement_temps_t {

    public:
	// The rval is the whole expression on the right side of the statement.
      statement_temps_t(NetScope*scope, const PExpr*rval);
      ~statement_temps_t();

      statement_temps_t(const statement_temps_t&) = delete;
      statement_temps_t& operator=(const statement_temps_t&) = delete;

	// Return the object for the statement that is elaborated in this
	// scope, or nil. If there is an rval, then it must be that of the
	// statement: the parts of an expression are not always evaluated.
      static statement_temps_t* find(const NetScope*scope,
				     const PExpr*rval = nullptr);

	// Assign the value to a new variable, and return its value.
      NetExpr* add(NetExpr*value);

	// Put the assignments before the statement.
      NetProc* wrap(NetProc*statement);

    private:
      NetScope*scope_;
      const PExpr*rval_;
      std::vector<NetProc*> assigns_;
      statement_temps_t*saved_;
      static statement_temps_t*current_;
};

/*
 * Follow the member path through the type. Return false if there are errors.
 */
extern bool elaborate_struct_part(Design*des, NetScope*scope,
				  const LineInfo&loc,
				  const netstruct_t*type,
				  const pform_name_t&member_path,
				  bool need_const, struct_part_t&part);

/*
 * Make the expression that reads the part from the value of the struct.
 */
extern NetExpr*select_struct_part(const LineInfo&loc, NetExpr*value,
				  struct_part_t&part);

/*
 * Make the l-value, which refers to a whole struct, refer to the part. Return
 * false if there are errors.
 */
extern bool set_struct_part(Design*des, const NetScope*scope,
			    const LineInfo&loc, NetAssign_*lv,
			    struct_part_t&part);

/*
 * Elaborate the value for a member of an unpacked struct that is an unpacked
 * array. The result is a vector, but the value of the expression can be a
 * member of a struct, an assignment pattern or an array variable.
 */
extern NetExpr*elab_struct_array(Design*des, NetScope*scope, PExpr*pe,
				 const netuarray_t*type, bool need_const);

/*
 * Convert the value of an array variable, or an array pattern, to the vector
 * for a member of the given type. Return nil if the value is something else.
 */
extern NetExpr*array_to_struct_array(Design*des, const LineInfo&loc,
				     const NetExpr*value,
				     const netuarray_t*type);

/*
 * Convert the value of a member that is an unpacked array to the form that is
 * used for the value of an array variable with the given type. The value is
 * that of the expression pe.
 */
extern NetExpr*struct_array_to_pattern(Design*des, const NetScope*scope,
				       const PExpr*pe, NetExpr*value,
				       const netuarray_t*type);

#endif /* IVL_struct_part_H */
