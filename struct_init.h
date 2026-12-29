#ifndef IVL_struct_init_H
#define IVL_struct_init_H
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

# include  "ivl_target.h"
# include  <vector>

class Design;
class NetNet;
class NetProc;
class NetScope;
class verinum;

/*
 * The variables of most types start with a value that is all x or all 0, and
 * the code generators know that value. The initial value of an unpacked
 * struct can be a mix of both. Such a variable is set by statements that are
 * executed before any other statement can use it.
 */

/*
 * Return true if the initial value of a variable of this type is not the
 * value that the code generators use.
 */
extern bool type_needs_init(ivl_type_t type);

/*
 * Return true if the variable needs a statement that sets its initial value.
 */
extern bool struct_needs_init(const NetNet*sig);

/*
 * Return true if the type is an unpacked struct, and the declaration of a
 * member gives an initial value.
 */
extern bool type_has_member_init(ivl_type_t type);

/*
 * Return the initial value of a variable (or of a word of an array).
 */
extern verinum variable_default_value(const NetNet*sig);

/*
 * Make the statements that initialize the variables in the scope of a
 * subroutine or block, and append them to the list. The input arguments are
 * not included. If the subroutine is automatic, then this is done for each
 * call. The variables of a static one, and also the result of a function, keep
 * their values, so this is only done once.
 */
extern void struct_init_statements(NetScope*scope, std::vector<NetProc*>&list);

/*
 * Make processes that initialize the other variables of the design. A
 * variable that is driven by a continuous assignment or by synthesized logic
 * is not initialized here, so call this when all of these are known.
 */
extern void elaborate_struct_inits(Design*des);

#endif /* IVL_struct_init_H */
