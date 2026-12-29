/*
 * Copyright (c) 2011-2026 Stephen Williams (steve@icarus.com)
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
# include  "netscalar.h"
# include  "netstruct.h"
# include  "netvector.h"
# include  <iostream>

# include  "ivl_assert.h"

using namespace std;

netstruct_t::~netstruct_t()
{
}

void netstruct_t::union_flag(bool flag, bool soft)
{
	// This MUST be called before any members are pushed into the
	// definition. This is because the append relies on this flag
	// being accurate.
      ivl_assert(*this, members_.empty());
      ivl_assert(*this, flag || !soft);
      union_ = flag;
      soft_union_ = soft;
}

void netstruct_t::packed(bool flag)
{
      ivl_assert(*this, members_.empty());
      packed_ = flag;
}

void netstruct_t::append_member(Design*des, const netstruct_t::member_t&val)
{
      ivl_assert(*this, val.net_type);

      members_.push_back(val);
	// IEEE1800-2017 25.9: Virtual interfaces shall not be used as
	// members of unions.
      if (union_ && dynamic_cast<const netvirtual_interface_t*>(val.net_type)) {
	    cerr << get_fileline() << ": error: "
		 << "Member " << val.name
		 << " of a union cannot be a virtual interface." << endl;
	    des->errors += 1;
	    return;
      }
      if (packed_) {
	    if (! members_.back().net_type->packed()) {
		  cerr << get_fileline() << ": error: "
		       << "Member " << members_.back().name
		       << " of packed struct/union"
		       << " must be packed." << endl;
		  des->errors += 1;
	    }
      }
      if (union_ && packed_ && !soft_union_ && members_.size() > 1 &&
	  !dynamic_cast<const netvirtual_interface_t*>(members_.front().net_type)) {
	    unsigned long expect_wid = members_.front().net_type->packed_width();
	    unsigned long got_wid = members_.back().net_type->packed_width();
	    if (expect_wid != got_wid) {
		  cerr << get_fileline() << ": error: "
		       << "Member " << val.name
		       << " of packed union"
		       << " is " << got_wid
		       << " bits, expecting " << expect_wid << " bits." << endl;
		  des->errors += 1;
	    }
      }
}

const netstruct_t::member_t* netstruct_t::packed_member(perm_string name, unsigned long&off) const
{
      unsigned long count_off = 0;
      for (size_t idx = members_.size() ; idx > 0 ; idx -= 1) {
	    if (members_[idx-1].name == name) {
		  off = count_off;
		  return &members_[idx-1];
	    }
	      // If this is not a union, then the members are lined up
	      // from LSB to MSB.  If this is a union, then all
	      // members are at offset 0.
	    if (!union_)
		  count_off += members_[idx-1].net_type->storage_width();
      }

      return 0;
}

/*
 * The members of an unpacked struct can be laid out in one vector, the same as
 * those of a packed struct, if each of the members can be stored in a vector.
 */
bool netstruct_t::vector_storage() const
{
      if (packed_)
	    return true;
      if (union_ || members_.empty())
	    return false;

      for (const member_t&cur : members_) {
	    if (cur.net_type->storage_width() < 0)
		  return false;
      }
      return true;
}

long netstruct_t::packed_width(void) const
{
      if (! vector_storage())
	    return -1;

	// If this is a packed union, then all the members are the
	// same width, so it is sufficient to return the width of any
	// single member.
      if (union_ && !soft_union_)
	    return members_.front().net_type->packed_width();

	// A soft packed union uses the largest member width.
      if (union_ && soft_union_) {
	    long res = 0;
	    for (size_t idx = 0 ; idx < members_.size() ; idx += 1) {
		  long wid = members_[idx].net_type->packed_width();
		  if (wid > res)
			res = wid;
	    }
	    return res;
      }

	// The width of a struct is the sum of member widths.
      long res = 0;
      for (size_t idx = 0 ; idx < members_.size() ; idx += 1)
	    res += members_[idx].net_type->storage_width();

      return res;
}

netranges_t netstruct_t::slice_dimensions() const
{
      netranges_t tmp;
      tmp .push_back(netrange_t(packed_width()-1, 0));
      return tmp;
}

ivl_variable_type_t netstruct_t::base_type() const
{
      if (! vector_storage())
	    return IVL_VT_NO_TYPE;

      for (size_t idx = 0 ;  idx < members_.size() ; idx += 1) {
	    if (members_[idx].data_type() != IVL_VT_BOOL)
		  return members_[idx].data_type();
      }

      return IVL_VT_BOOL;
}

/*
 * The members of an unpacked struct are separate variables, so each of them
 * has the initial value from its declaration, or the default value of its own
 * type. A packed struct is a single vector.
 */
verinum netstruct_t::default_value() const
{
      if (packed_)
	    return ivl_type_s::default_value();

      verinum res (verinum::Vx, packed_width());
      unsigned long off = 0;
      for (size_t idx = members_.size() ; idx > 0 ; idx -= 1) {
	    const member_t&cur = members_[idx-1];
	    res.set(off, cur.default_value());
	    off += cur.net_type->storage_width();
      }
      return res;
}

verinum netstruct_t::two_state_bits() const
{
      if (packed_)
	    return ivl_type_s::two_state_bits();

      verinum res (verinum::V0, packed_width());
      unsigned long off = 0;
      for (size_t idx = members_.size() ; idx > 0 ; idx -= 1) {
	    const member_t&cur = members_[idx-1];
	    res.set(off, cur.net_type->two_state_bits());
	    off += cur.net_type->storage_width();
      }
      return res;
}

bool netstruct_t::test_compatibility(ivl_type_t that) const
{
	// Only a value of the same type can be assigned to an unpacked
	// struct (IEEE1800-2017 6.22).
      if (!packed_)
	    return test_equivalence(that);

      return packed_type_compatible(that);
}

bool netstruct_t::test_equivalence(ivl_type_t that) const
{
      if (!packed_)
	    return this == that;

      return packed_types_equivalent(this, that);
}
