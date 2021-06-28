# == Schema Information
#
# Table name: transaction_rules
#
#  id         :bigint           not null, primary key
#  deleted_at :datetime
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  rule_id    :bigint
#  tran_id    :bigint
#
# Indexes
#
#  index_transaction_rules_on_deleted_at           (deleted_at)
#  index_transaction_rules_on_rule_id              (rule_id)
#  index_transaction_rules_on_rule_id_and_tran_id  (rule_id,tran_id) UNIQUE
#  index_transaction_rules_on_tran_id              (tran_id)
#
class TransactionRule < ApplicationRecord
  validates_uniqueness_of :tran, scope: :rule
  belongs_to :tran
  belongs_to :rule
  # look up deleted records with `TransactionRule.unscoped`
  # be aware of gotchas here: https://www.ombulabs.com/blog/ruby/rails/best-practices/why-using-default-scope-is-a-bad-idea.html
  default_scope -> { where(deleted_at: nil) }
end
