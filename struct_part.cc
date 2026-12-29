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

# include  "struct_part.h"
# include  "compiler.h"
# include  "netmisc.h"
# include  "netparray.h"
# include  "netstruct.h"
# include  "netvector.h"
# include  "PExpr.h"
# include  <cstdlib>
# include  <iostream>
# include  <iterator>
# include  <memory>
# include  "ivl_assert.h"

using namespace std;

/*
 * Evaluate an index that must be constant. If the value has undefined bits,
 * then only clear the defined flag. Return false if there are errors.
 */
static bool constant_index(Design*des, NetScope*scope, PExpr*expr,
			   long&value, bool&defined)
{
      NetExpr::Ptr tmp(elab_and_eval(des, scope, expr, -1, true));
      if (!tmp)
	    return false;

      if (!dynamic_cast<const NetEConst*>(tmp.get())) {
	    cerr << expr->get_fileline() << ": error: The index expression "
		 << *expr << " must be constant here." << endl;
	    des->errors += 1;
	    return false;
      }

      if (!eval_as_long(value, tmp.get()))
	    defined = false;
      return true;
}

/*
 * Apply one index to the part. The index selects from the given dimension of
 * the part, and the stride is the width of an element of that dimension.
 */
static bool select_elements(Design*des, NetScope*scope,
			    const name_component_t&comp,
			    const index_component_t&index,
			    const netrange_t&dim, unsigned long stride,
			    bool need_const, struct_part_t&part)
{
      const LineInfo&loc = *index.msb;
      const bool down = dim.get_msb() >= dim.get_lsb();
      unsigned long count = 1;
      bool is_up = true;
      bool defined = true;
      NetExpr::Ptr expr;

      if (index.sel == index_component_t::SEL_PART) {
	    long msb = 0, lsb = 0;
	    if (!constant_index(des, scope, index.msb, msb, defined)
		|| !constant_index(des, scope, index.lsb, lsb, defined))
		  return false;
	    if (defined && msb != lsb && (msb > lsb) != down) {
		  cerr << loc.get_fileline() << ": error: The part select of "
		       << "struct member " << comp << " is out of order."
		       << endl;
		  des->errors += 1;
		  return false;
	    }
	    if (defined)
		  count = 1 + labs(msb - lsb);
	    is_up = down;
	    expr.reset(make_const_val_s(lsb));
	    expr->set_line(loc);
      } else {
	    if (index.sel != index_component_t::SEL_BIT) {
		  long wid = 0;
		  bool wid_defined = true;
		  if (!constant_index(des, scope, index.lsb, wid, wid_defined))
			return false;
		  if (!wid_defined || wid <= 0) {
			cerr << loc.get_fileline() << ": error: The width of "
			     << "the indexed part select of struct member "
			     << comp << " must be greater than zero." << endl;
			des->errors += 1;
			return false;
		  }
		  count = wid;
		  is_up = index.sel == index_component_t::SEL_IDX_UP;
	    }
	    expr.reset(elab_and_eval(des, scope, index.msb, -1, need_const));
	    if (!expr)
		  return false;
	    if (!type_is_vectorable(expr->expr_type())
		|| is_whole_unpacked_array_expr(expr.get())) {
		  cerr << loc.get_fileline() << ": error: Invalid index "
		       << *index.msb << " for struct member " << comp << "."
		       << endl;
		  des->errors += 1;
		  return false;
	    }
      }

      struct_part_t::select_t sel;
      sel.off = part.off;
      sel.value_wid = dim.width() * stride;
      sel.stride = stride;
      sel.count = count;
      sel.index.reset(normalize_variable_base(expr.release(), dim.get_msb(),
					      dim.get_lsb(), count, is_up, 0));
      eval_expr(sel.index);
      part.wid = count * stride;

      if (dynamic_cast<const NetEConst*>(sel.index.get())) {
	    long idx = 0;
	    if (!eval_as_long(idx, sel.index.get()))
		  defined = false;
	    const long last = idx + (long)count - 1;
	    const long size = dim.width();
	      // This is also an error for a vector with more than one packed
	      // dimension.
	    if (index.sel != index_component_t::SEL_BIT && stride > 1
		&& defined && (idx < 0 || last >= size)) {
		  cerr << loc.get_fileline() << ": error: The part select of "
		       << "struct member " << comp << " exceeds the declared "
		       << "bounds." << endl;
		  des->errors += 1;
		  return false;
	    }
	    if (idx >= size || last < 0)
		  defined = false;
	    if (warn_ob_select && (!defined || idx < 0 || last >= size)) {
		  cerr << loc.get_fileline() << ": warning: The select of "
		       << "struct member " << comp << " is undefined or out "
		       << "of range." << endl;
	    }
	    if (!defined) {
		  part.undefined = true;
		  return true;
	    }
	    if (idx >= 0 && last < size) {
		  part.off += idx * (long)stride;
		  return true;
	    }
      }

      part.selects.push_back(std::move(sel));
      part.off = 0;
      return true;
}

/*
 * Return the type of the element that the given number of indices select from
 * a value of a packed type, or nil if they do not select a whole element.
 */
static ivl_type_t packed_element(ivl_type_t type, size_t count)
{
      while (count > 0) {
	    const netparray_t*array = dynamic_cast<const netparray_t*>(type);
	    if (!array || array->static_dimensions().size() > count)
		  return nullptr;
	    count -= array->static_dimensions().size();
	    type = array->element_type();
      }
      return type;
}

/*
 * Apply the indices of a component of the member path to the part.
 */
static bool select_indices(Design*des, NetScope*scope, const LineInfo&loc,
			   const name_component_t&comp, bool need_const,
			   struct_part_t&part)
{
      auto cur = comp.index.begin();

	// The first indices select an element of an unpacked array. If there
	// are not enough of them, then the part is an array of the remaining
	// dimensions.
      while (cur != comp.index.end()) {
	    const netuarray_t*array = dynamic_cast<const netuarray_t*>(part.type);
	    if (!array)
		  break;

	    const netranges_t&dims = array->static_dimensions();
	    unsigned long value_wid = part.wid;
	    size_t idx = 0;
	    for ( ; idx < dims.size() && cur != comp.index.end() ; ++idx, ++cur) {
		  if (cur->sel != index_component_t::SEL_BIT) {
			cerr << loc.get_fileline() << ": sorry: Slices of the "
			     << "unpacked array " << comp.name << ", which is "
			     << "a struct member, are not supported." << endl;
			des->errors += 1;
			return false;
		  }
		  value_wid /= dims[idx].width();
		  if (!select_elements(des, scope, comp, *cur, dims[idx],
				       value_wid, need_const, part))
			return false;
	    }
	    if (idx < dims.size()) {
		  netranges_t rest (dims.begin() + idx, dims.end());
		  part.type = new netuarray_t(rest, array->element_type());
	    } else {
		  part.type = array->element_type();
	    }
      }

      const size_t count = distance(cur, comp.index.end());
      if (count == 0)
	    return true;

      const netranges_t dims = part.type->slice_dimensions();
      if (!part.type->packed() || part.type->get_scalar()
	  || count > dims.size()) {
	    cerr << loc.get_fileline() << ": error: Struct member " << comp
		 << " of type `" << *part.type << "` can not be indexed "
		 << "this way." << endl;
	    des->errors += 1;
	    return false;
      }

      unsigned long value_wid = part.wid;
      for (auto dim = dims.begin() ; cur != comp.index.end() ; ++cur, ++dim) {
	    const bool last = std::next(cur) == comp.index.end();
	    if (!cur->msb || (!last && cur->sel != index_component_t::SEL_BIT)) {
		  cerr << loc.get_fileline() << ": error: Invalid select of "
		       << "struct member " << comp << "." << endl;
		  des->errors += 1;
		  return false;
	    }
	    value_wid /= dim->width();
	    if (!select_elements(des, scope, comp, *cur, *dim, value_wid,
				 need_const, part))
		  return false;
      }

      ivl_type_t elem_type = nullptr;
      if (comp.index.back().sel == index_component_t::SEL_BIT)
	    elem_type = packed_element(part.type, count);
      if (elem_type)
	    part.type = elem_type;
      else
	    part.whole = false;

      return true;
}

bool elaborate_struct_part(Design*des, NetScope*scope, const LineInfo&loc,
			   const netstruct_t*struct_type,
			   const pform_name_t&member_path,
			   bool need_const, struct_part_t&part)
{
      part.type = struct_type;
      part.wid = struct_type->packed_width();

      for (const name_component_t&comp : member_path) {
	    if (part.whole)
		  struct_type = dynamic_cast<const netstruct_t*>(part.type);
	    else
		  struct_type = nullptr;

	    if (part.whole && dynamic_cast<const netuarray_t*>(part.type)) {
		  cerr << loc.get_fileline() << ": sorry: The method "
		       << comp.name << " of an unpacked array that is a "
		       << "struct member is not supported." << endl;
		  des->errors += 1;
		  return false;
	    }

	    unsigned long member_off;
	    const netstruct_t::member_t*member = struct_type
		  ? struct_type->packed_member(comp.name, member_off) : nullptr;
	    if (!member) {
		  cerr << loc.get_fileline() << ": error: There is no member "
		       << comp.name << " in type `" << *part.type << "`."
		       << endl;
		  des->errors += 1;
		  return false;
	    }

	    if (member->invalid) {
		    // This has been reported already.
		  des->errors += 1;
		  return false;
	    }

	    part.off += member_off;
	    part.type = member->net_type;
	    part.wid = member->net_type->storage_width();
	    if (!select_indices(des, scope, loc, comp, need_const, part))
		  return false;
      }

      return true;
}

NetExpr* select_struct_part(const LineInfo&loc, NetExpr*value,
			    struct_part_t&part)
{
      const bool is_bool = part.type->base_type() == IVL_VT_BOOL;
	// The word of an array can be undefined, too.
      const NetESignal*sig = dynamic_cast<const NetESignal*>(value);
      const bool can_be_undefined = !part.selects.empty()
	    || (sig && sig->word_index()
		&& !dynamic_cast<const NetEConst*>(sig->word_index()));

      if (part.undefined) {
	    delete value;
	    NetExpr*tmp;
	    if (part.whole && is_unpacked_vector_type(part.type)) {
		  tmp = new NetEConst(part.type, verinum(verinum::Vx, part.wid));
		  tmp = cast_struct_members(tmp, part.type);
		  eval_expr(tmp);
	    } else {
		  tmp = is_bool ? make_const_0(part.wid) : make_const_x(part.wid);
	    }
	    tmp->set_line(loc);
	    return tmp;
      }

	// The value of each select is limited to the elements that can be
	// selected, so that an index that is out of range gives undefined
	// bits and not the bits of other members.
      for (struct_part_t::select_t&cur : part.selects) {
	    if (cur.off != 0 || cur.value_wid != value->expr_width()) {
		  value = new NetESelect(value, make_const_val(cur.off),
					 cur.value_wid);
		  value->set_line(loc);
	    }
	    NetExpr*base = cur.index.release();
	    if (cur.stride > 1)
		  base = scale_expr_by_const(base, cur.stride);
	      // The value can be 2-state, but the select can be undefined.
	    const unsigned wid = cur.count * cur.stride;
	    value = new NetESelect(value, base, wid,
				   new netvector_t(IVL_VT_LOGIC, wid-1, 0));
	    value->set_line(loc);
      }

	// These undefined bits are 0 if the type is 2-state.
      if (is_bool && can_be_undefined)
	    value = cast_to_int2(value, value->expr_width());

      NetExpr*base = make_const_val(part.off);
      NetESelect*res = part.whole
	    ? new NetESelect(value, base, part.wid, part.type)
	    : new NetESelect(value, base, part.wid);
      res->set_line(loc);
      return part.whole && can_be_undefined
	    ? cast_struct_members(res, part.type) : res;
}

/*
 * Return true if it is known that the expression can be evaluated more than
 * one time without any other effect.
 */
static bool can_repeat(const NetExpr*expr)
{
      if (!expr || dynamic_cast<const NetEConst*>(expr))
	    return true;
      if (const NetESignal*sig = dynamic_cast<const NetESignal*>(expr))
	    return can_repeat(sig->word_index());
      if (const NetEProperty*prop = dynamic_cast<const NetEProperty*>(expr))
	    return can_repeat(prop->get_base()) && can_repeat(prop->get_index());
      if (const NetESelect*sel = dynamic_cast<const NetESelect*>(expr))
	    return can_repeat(sel->sub_expr()) && can_repeat(sel->select());
      if (const NetEBinary*bin = dynamic_cast<const NetEBinary*>(expr))
	    return can_repeat(bin->left()) && can_repeat(bin->right());
      if (const NetEUnary*una = dynamic_cast<const NetEUnary*>(expr)) {
	    switch (una->op()) {
		case 'i': // ++ and --
		case 'I':
		case 'd':
		case 'D':
		  return false;
		default:
		  return can_repeat(una->expr());
	    }
      }
      if (const NetETernary*ter = dynamic_cast<const NetETernary*>(expr))
	    return can_repeat(ter->cond_expr()) && can_repeat(ter->true_expr())
		  && can_repeat(ter->false_expr());
      return false;
}

statement_temps_t* statement_temps_t::current_ = nullptr;

statement_temps_t::statement_temps_t(NetScope*scope, const PExpr*rval)
: scope_(scope), rval_(rval), saved_(current_)
{
      current_ = this;
}

statement_temps_t::~statement_temps_t()
{
      current_ = saved_;
      for (NetProc*cur : assigns_)
	    delete cur;
}

statement_temps_t* statement_temps_t::find(const NetScope*scope,
					   const PExpr*rval)
{
      if (!current_ || current_->scope_ != scope)
	    return nullptr;
      if (rval && rval != current_->rval_)
	    return nullptr;
      return current_;
}

NetExpr* statement_temps_t::add(NetExpr*value)
{
      const unsigned wid = value->expr_width();
      NetNet*tmp = new NetNet(scope_, scope_->local_symbol(), NetNet::REG,
			      new netvector_t(value->expr_type(), wid-1, 0,
					      value->has_sign()));
      tmp->set_line(*value);
      tmp->local_flag(true);

      NetAssign*stmt = new NetAssign(new NetAssign_(tmp), value);
      stmt->set_line(*value);
      assigns_.push_back(stmt);

      NetESignal*res = new NetESignal(tmp);
      res->set_line(*value);
      return res;
}

NetProc* statement_temps_t::wrap(NetProc*statement)
{
      if (!statement || assigns_.empty())
	    return statement;

      NetBlock*blk = new NetBlock(NetBlock::SEQU, nullptr);
      blk->set_line(*statement);
      for (NetProc*cur : assigns_)
	    blk->append(cur);
      blk->append(statement);
      assigns_.clear();
      return blk;
}

/*
 * Make the bit offset of the element that is nr elements behind the first
 * element of the select. This is undefined if the element is out of range, so
 * that a write to it is ignored.
 */
static NetExpr* element_offset(const LineInfo&loc,
			       const struct_part_t::select_t&sel,
			       unsigned long nr)
{
      const unsigned long size = sel.value_wid / sel.stride;

	// Look up the offset in a table if the index can be evaluated only
	// one time.
      if (!can_repeat(sel.index.get())) {
	    ivl_assert(loc, nr == 0);
	    verinum table(verinum::V0, size * integer_width);
	    for (unsigned long idx = 0; idx < size; idx += 1)
		  table.set(idx * integer_width,
			    verinum((uint64_t)(idx * sel.stride), integer_width));
	    NetEConst*table_expr = new NetEConst(table);
	    table_expr->set_line(loc);
	    NetExpr*base = scale_expr_by_const(sel.index->dup_expr(),
					       integer_width);
	    NetESelect*res = new NetESelect(table_expr, base, integer_width);
	    res->set_line(loc);
	    return res;
      }

      NetExpr*index = sel.index->dup_expr();
      unsigned sum_wid = index->expr_width() + 1;
      while (sum_wid < integer_width && (nr >> (sum_wid - 2)) != 0)
	    sum_wid += 1;
      if (index->has_sign() && sum_wid < integer_width) {
	      // The index can be negative without the offset. Hide the sign
	      // of the sum, since the operators below are unsigned.
	    index = pad_to_width(index, sum_wid, loc);
	    if (nr > 0) {
		  verinum nr_val ((uint64_t)nr, sum_wid);
		  nr_val.has_sign(true);
		  index = new NetEBAdd('+', index, new NetEConst(nr_val),
				       sum_wid, true);
		  index->set_line(loc);
	    }
	    index = new NetESelect(index, nullptr, sum_wid);
	    index->set_line(loc);
      } else if (nr > 0) {
	    index = add_offset_exprs(index, make_const_val(nr));
      }

	// The comparison is unsigned, so this also finds a negative index.
      verinum size_val ((uint64_t)size, max(index->expr_width(), integer_width));
      NetEConst*size_expr = new NetEConst(size_val);
      size_expr->set_line(loc);
      NetExpr*in_range = new NetEBComp('<', pad_to_width(index->dup_expr(),
							 size_val.len(), loc),
				       size_expr);
      in_range->set_line(loc);

      NetExpr*off = index;
      if (sel.stride > 1)
	    off = scale_expr_by_const(off, sel.stride);
      const unsigned wid = off->expr_width();
      NetEConst*no_off = make_const_x(wid);
      no_off->set_line(loc);
      NetETernary*res = new NetETernary(in_range, off, no_off, wid, false);
      res->set_line(loc);
      return res;
}

/*
 * Return true if this is also known for all index expressions that select the
 * variable or property of the l-value.
 */
static bool can_repeat(const NetAssign_*lv)
{
      for ( ; lv ; lv = lv->nest()) {
	    if (!can_repeat(lv->word()))
		  return false;
      }
      return true;
}

bool set_struct_part(Design*des, const NetScope*scope, const LineInfo&loc,
		     NetAssign_*lv, struct_part_t&part)
{
      if (part.undefined) {
	    lv->set_part(new NetEConst(verinum(verinum::Vx)), part.type,
			 part.wid);
	    return true;
      }

	// Collect the variable part of the offset. Only the last select can
	// be a select of more than one element.
      NetExpr::Ptr base;
      struct_part_t::select_t*slice = nullptr;
      long off = part.off;
      for (struct_part_t::select_t&cur : part.selects) {
	    off += cur.off;
	    if (cur.count > 1) {
		  slice = &cur;
		  continue;
	    }
	    NetExpr*tmp = element_offset(loc, cur, 0);
	    base.reset(base ? add_offset_exprs(base.release(), tmp) : tmp);
      }

      NetExpr*off_expr = make_const_val(off);
      off_expr->set_line(loc);
      if (base)
	    base.reset(add_offset_exprs(base.release(), off_expr));
      else
	    base.reset(off_expr);

      if (!slice) {
	    if (part.whole)
		  lv->set_part(base.release(), part.type);
	    else
		  lv->set_part(base.release(), part.type, part.wid);
	    return true;
      }

	// Some of the elements can be out of range, so assign each element
	// of the slice on its own. All of them use the same indices.
      if (statement_temps_t*temps = statement_temps_t::find(scope)) {
	    if (!can_repeat(lv->word()))
		  lv->set_word(temps->add(lv->release_word()));
	    if (!can_repeat(base.get()))
		  base.reset(temps->add(base.release()));
	    if (!can_repeat(slice->index.get()))
		  slice->index.reset(temps->add(slice->index.release()));
      }
      if (!can_repeat(slice->index.get()) || !can_repeat(base.get())
	  || !can_repeat(lv)) {
	    cerr << loc.get_fileline() << ": sorry: The index of this part "
		 << "select of a struct member is too complex for an l-value."
		 << endl;
	    des->errors += 1;
	    return false;
      }

      NetAssign_*cur = lv;
      for (unsigned long idx = 0; idx < slice->count; idx += 1) {
	    if (idx > 0) {
		  cur->more = lv->dup_target();
		  cur = cur->more;
	    }
	    NetExpr*tmp = add_offset_exprs(element_offset(loc, *slice, idx),
					   base->dup_expr());
	    eval_expr(tmp);
	    cur->set_part(tmp, part.type, slice->stride);
      }
      return true;
}

/*
 * Make the vector for a dimension of the array, and all dimensions after it.
 * The items of a pattern are in the order of increasing indices.
 */
static NetExpr* pattern_to_vector(Design*des, const NetEArrayPattern*pattern,
				  const netuarray_t*type, size_t dim)
{
      const netrange_t&range = type->static_dimensions()[dim];
      const size_t count = range.width();
      if (pattern->item_size() != count)
	    return nullptr;

      ivl_type_t elem_type = type->element_type();
      const bool last_dim = dim + 1 == type->static_dimensions().size();
      const bool down = range.get_msb() >= range.get_lsb();

      unique_ptr<NetEConcat> res (last_dim && dim == 0
				  ? new NetEConcat(count, type)
				  : new NetEConcat(count, 1, type->base_type()));
      res->set_line(*pattern);
      for (size_t idx = 0 ; idx < count ; idx += 1) {
	    const NetExpr*item = pattern->item(down ? count - 1 - idx : idx);
	    if (!item)
		  return nullptr;

	    const NetEArrayPattern*sub = dynamic_cast<const NetEArrayPattern*>(item);
	    NetExpr*tmp;
	    if (sub && !last_dim) {
		  tmp = pattern_to_vector(des, sub, type, dim + 1);
	    } else if (sub) {
		  const netuarray_t*sub_type =
			dynamic_cast<const netuarray_t*>(elem_type);
		  tmp = sub_type ? pattern_to_vector(des, sub, sub_type, 0)
				 : nullptr;
	    } else {
		  tmp = item->dup_expr();
		  if (tmp->expr_width() != (unsigned long)elem_type->storage_width())
			tmp = cast_to_width(tmp, elem_type->storage_width(),
					    tmp->has_sign(), *item);
		  if (elem_type->base_type() == IVL_VT_BOOL)
			tmp = cast_to_int2(tmp, tmp->expr_width());
	    }
	    if (!tmp)
		  return nullptr;
	    res->set(idx, tmp);
      }

      return res.release();
}

/*
 * Make the vector from the words of an array variable.
 */
static NetExpr* words_to_vector(NetNet*sig, const netuarray_t*type,
				const LineInfo&loc)
{
      const netranges_t&dims = sig->unpacked_dims();
      const unsigned long count = sig->unpacked_count();

      NetEConcat*res = new NetEConcat(count, type);
      res->set_line(loc);
      for (unsigned long nr = 0 ; nr < count ; nr += 1) {
	      // The vector starts with the leftmost element of each
	      // dimension, but the first word is that with the lowest index.
	    unsigned long rest = nr;
	    unsigned long word = 0;
	    unsigned long stride = 1;
	    for (size_t dim = dims.size() ; dim > 0 ; dim -= 1) {
		  const unsigned long wid = dims[dim-1].width();
		  unsigned long idx = rest % wid;
		  rest /= wid;
		  if (dims[dim-1].get_msb() >= dims[dim-1].get_lsb())
			idx = wid - 1 - idx;
		  word += idx * stride;
		  stride *= wid;
	    }
	    NetESignal*tmp = new NetESignal(sig, make_const_val(word));
	    tmp->set_line(loc);
	    res->set(nr, tmp);
      }
      return res;
}

static void sorry_struct_array_value(Design*des, const PExpr*pe)
{
      cerr << pe->get_fileline() << ": sorry: The expression `" << *pe
	   << "` is not supported as the value of an unpacked array that "
	   << "is a struct member." << endl;
      des->errors += 1;
}

NetExpr* array_to_struct_array(Design*des, const LineInfo&loc,
			       const NetExpr*value, const netuarray_t*type)
{
      if (const NetEArrayPattern*pattern =
	  dynamic_cast<const NetEArrayPattern*>(value))
	    return pattern_to_vector(des, pattern, type, 0);

      const NetESignal*sig = dynamic_cast<const NetESignal*>(value);
      if (sig && sig->sig()->unpacked_dimensions() > 0 && !sig->word_index())
	    return words_to_vector(const_cast<NetNet*>(sig->sig()), type, loc);

      return nullptr;
}

NetExpr* elab_struct_array(Design*des, NetScope*scope, PExpr*pe,
			   const netuarray_t*type, bool need_const)
{
      if (dynamic_cast<const PETernary*>(pe) || dynamic_cast<const PEConcat*>(pe)) {
	    sorry_struct_array_value(des, pe);
	    return nullptr;
      }

      const PEIdent*id = dynamic_cast<const PEIdent*>(pe);
      const bool is_member = id && id->is_unpacked_struct_member(des, scope);

      const unsigned errors = des->errors;
      NetExpr::Ptr val (is_member
			? elab_unpacked_struct(des, scope, pe, type, need_const)
			: elaborate_rval_expr(des, scope, type, pe, need_const));
      if (!val)
	    return nullptr;

      if (is_member) {
	    if (type->type_compatible(val->net_type()))
		  return val.release();
	    cerr << pe->get_fileline() << ": error: The type of `" << *pe
		 << "` is not the type of the array that it is assigned to."
		 << endl;
	    des->errors += 1;
	    return nullptr;
      }

      NetExpr*res = array_to_struct_array(des, *pe, val.get(), type);
      if (!res && errors == des->errors)
	    sorry_struct_array_value(des, pe);
      return res;
}

/*
 * Select the elements of a dimension of the array from the vector, which has
 * the first element in the most significant bits.
 */
static NetExpr* vector_to_pattern(const NetExpr*value, const netuarray_t*type,
				  size_t dim, unsigned long off, unsigned long wid)
{
      const netrange_t&range = type->static_dimensions()[dim];
      const size_t count = range.width();
      const bool down = range.get_msb() >= range.get_lsb();
      const bool last_dim = dim + 1 == type->static_dimensions().size();
      const netuarray_t*sub_type =
	    dynamic_cast<const netuarray_t*>(type->element_type());

      wid /= count;
      vector<NetExpr*> items (count);
      for (size_t idx = 0 ; idx < count ; idx += 1) {
	    const unsigned long item_off = off + wid * (down ? idx : count-1-idx);
	    if (!last_dim) {
		  items[idx] = vector_to_pattern(value, type, dim + 1,
						 item_off, wid);
	    } else if (sub_type) {
		  items[idx] = vector_to_pattern(value, sub_type, 0,
						 item_off, wid);
	    } else {
		  items[idx] = new NetESelect(value->dup_expr(),
					      make_const_val(item_off), wid,
					      type->element_type());
		  items[idx]->set_line(*value);
	    }
      }
      NetEArrayPattern*res = new NetEArrayPattern(type, items);
      res->set_line(*value);
      return res;
}

NetExpr* struct_array_to_pattern(Design*des, const NetScope*scope,
				 const PExpr*pe, NetExpr*value,
				 const netuarray_t*type)
{

      const NetExpr*source = value;
      if (const NetEBCast2*cast = dynamic_cast<const NetEBCast2*>(source))
	    source = cast->left();
      if (!can_repeat(source)) {
	    if (statement_temps_t*temps = statement_temps_t::find(scope, pe))
		  source = value = temps->add(value);
      }

      NetExpr::Ptr val (value);
      if (!can_repeat(source)) {
	    cerr << value->get_fileline() << ": sorry: The index of this "
		 << "struct member is too complex to assign the whole member "
		 << "to an array variable." << endl;
	    des->errors += 1;
	    return nullptr;
      }

      return vector_to_pattern(value, type, 0, 0, value->expr_width());
}
