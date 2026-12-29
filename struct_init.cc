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

# include  "struct_init.h"
# include  "compiler.h"
# include  "netlist.h"
# include  "netmisc.h"
# include  "netstruct.h"
# include  "netvector.h"
# include  "ivl_assert.h"

using namespace std;

verinum variable_default_value(const NetNet*sig)
{
      if (const netstruct_t*type = unpacked_struct_type(sig->net_type()))
	    return type->default_value();

      return verinum(sig->data_type() == IVL_VT_BOOL ? verinum::V0
						     : verinum::Vx,
		     sig->vector_width());
}

bool type_needs_init(ivl_type_t type)
{
      if (!unpacked_struct_type(type))
	    return false;

      const verinum::V normal = type->base_type() == IVL_VT_BOOL ? verinum::V0
								 : verinum::Vx;
      const verinum value = type->default_value();
      for (unsigned idx = 0 ; idx < value.len() ; idx += 1) {
	    if (value[idx] != normal)
		  return true;
      }
      return false;
}

bool struct_needs_init(const NetNet*sig)
{
      return type_needs_init(sig->net_type());
}

bool type_has_member_init(ivl_type_t type)
{
      if (!unpacked_struct_type(type))
	    return false;

      const verinum value = type->default_value();
      const verinum two_state = type->two_state_bits();
      for (unsigned idx = 0 ; idx < value.len() ; idx += 1) {
	    if (value[idx] != (two_state[idx] == verinum::V1 ? verinum::V0
							     : verinum::Vx))
		  return true;
      }
      return false;
}

static NetAssign* make_init_assign(NetNet*sig, NetExpr*word)
{
      NetAssign_*lval = new NetAssign_(sig);
      if (word)
	    lval->set_word(word);
      NetEConst*value = new NetEConst(sig->net_type(),
				      variable_default_value(sig));
      value->set_line(*sig);
      NetAssign*res = new NetAssign(lval, value);
      res->set_line(*sig);
      return res;
}

static NetProc* make_init_statement(NetNet*sig)
{
      if (sig->unpacked_dimensions() == 0)
	    return make_init_assign(sig, nullptr);

	// for (idx = 0 ; idx < count ; idx += 1) sig[idx] = <value>;
      NetNet*idx_sig = new NetNet(sig->scope(), sig->scope()->local_symbol(),
				  NetNet::REG, &netvector_t::atom2s32);
      idx_sig->set_line(*sig);
      idx_sig->local_flag(true);

      NetESignal*word = new NetESignal(idx_sig);
      word->set_line(*sig);
      NetProc*body = make_init_assign(sig, word);

      NetESignal*idx = new NetESignal(idx_sig);
      idx->set_line(*sig);
      NetEBComp*cond = new NetEBComp('<', idx,
				     make_const_val_s(sig->unpacked_count()));
      cond->set_line(*sig);

      NetAssign*step = new NetAssign(new NetAssign_(idx_sig), '+',
				     make_const_val_s(1));
      step->set_line(*sig);

      NetForLoop*loop = new NetForLoop(idx_sig, make_const_val_s(0), cond,
				       body, step);
      loop->set_line(*sig);
      return loop;
}

/*
 * Some bits of this variable are driven by continuous assignments, and others
 * by statements. Initialize the bits that are not driven.
 */
static void init_undriven_bits(NetNet*sig, vector<NetProc*>&list)
{
      const verinum value = variable_default_value(sig);

      for (unsigned word = 0 ; word < sig->unpacked_count() ; word += 1) {
	    unsigned off = 0;
	    while (off < value.len()) {
		  if (sig->test_part_driven(off, off, word)) {
			off += 1;
			continue;
		  }
		  unsigned wid = 1;
		  while (off + wid < value.len()
			 && !sig->test_part_driven(off + wid, off + wid, word))
			wid += 1;

		  NetAssign_*lval = new NetAssign_(sig);
		  if (sig->unpacked_dimensions() > 0)
			lval->set_word(make_const_val(word));
		  lval->set_part(make_const_val(off), wid);

		  verinum part (verinum::Vx, wid);
		  for (unsigned idx = 0 ; idx < wid ; idx += 1)
			part.set(idx, value[off + idx]);
		  NetEConst*part_expr = new NetEConst(part);
		  part_expr->set_line(*sig);

		  NetAssign*stmt = new NetAssign(lval, part_expr);
		  stmt->set_line(*sig);
		  list.push_back(stmt);
		  off += wid;
	    }
      }
}

/*
 * The local symbol of the loop index is added to the scope, so collect the
 * variables before the statements are made.
 */
static vector<NetNet*> variables_to_init(const NetScope*scope)
{
      vector<NetNet*> res;
      for (const auto&cur : scope->signals()) {
	    NetNet*sig = cur.second;
	    if (sig->type() != NetNet::REG && !sig->coerced_to_uwire())
		  continue;
	      // The bits of a net that have no driver are z, and not x.
	    if (struct_needs_init(sig)
		|| (sig->coerced_to_uwire()
		    && unpacked_struct_type(sig->net_type())))
		  res.push_back(sig);
      }
      return res;
}

void struct_init_statements(NetScope*scope, vector<NetProc*>&list)
{
      for (NetNet*sig : variables_to_init(scope)) {
	    if (sig->port_type() == NetNet::PINPUT
		|| sig->port_type() == NetNet::PINOUT
		|| sig->port_type() == NetNet::PREF)
		  continue;
	    list.push_back(make_init_statement(sig));
      }
}

/*
 * Return true if the process that sets the variable has been replaced by
 * synthesized logic.
 */
static bool driven_by_logic(NetNet*sig)
{
      for (const Link*cur = sig->pin(0).nexus()->first_nlink()
		 ; cur ; cur = cur->next_nlink()) {
	    if (cur->get_dir() == Link::OUTPUT
		&& !dynamic_cast<const NetNet*>(cur->get_obj()))
		  return true;
      }
      return false;
}

static void make_init_process(Design*des, NetScope*scope,
			      const vector<NetProc*>&stmts)
{
      if (stmts.empty())
	    return;

      NetBlock*blk = new NetBlock(NetBlock::SEQU, nullptr);
      blk->set_line(*stmts.front());
      for (NetProc*cur : stmts)
	    blk->append(cur);

      NetProcTop*top = new NetProcTop(scope, IVL_PR_INITIAL, blk);
      top->set_line(*blk);
      top->attribute(perm_string::literal("_ivl_schedule_init"), verinum(1));
      des->add_process_first(top);
}

/*
 * Make a process for each module, so that it can also be the first process of
 * the module if the target does not support this attribute.
 */
static void init_scope_tree(Design*des, NetScope*scope)
{
      switch (scope->type()) {
	  case NetScope::TASK:
	  case NetScope::FUNC:
	  case NetScope::BEGIN_END:
	  case NetScope::FORK_JOIN:
	      // These have been done by struct_init_statements().
	    break;
	  default: {
	    vector<NetProc*> stmts;
	    for (NetNet*sig : variables_to_init(scope)) {
		  if (sig->type() == NetNet::REG) {
			if (!driven_by_logic(sig))
			      stmts.push_back(make_init_statement(sig));
		  }
		    // If there are only continuous assignments, then the
		    // default value is a constant driver.
		  else if (sig->peek_lref() > 0) {
			init_undriven_bits(sig, stmts);
		  }
	    }
	    make_init_process(des, scope, stmts);
	    break;
	  }
      }

      for (const auto&cur : scope->children())
	    init_scope_tree(des, cur.second);
}

void elaborate_struct_inits(Design*des)
{
      for (NetScope*scope : des->find_package_scopes())
	    init_scope_tree(des, scope);
      for (NetScope*scope : des->find_root_scopes())
	    init_scope_tree(des, scope);
}
