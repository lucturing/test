# account_ids =
#   Account.fbo.where('created_at <= ?', 1.month.ago.end_of_month).pluck(:id)

# accounts_owed_in_cents = {}
# messages = []
# account_ids.map do |id|
#   d = 1.month.ago.beginning_of_month.to_date
#   e = 1.month.ago.end_of_month.to_date
#   daily_amounts = []
#   while d <= e
#     tx =
#       Tran
#         .where(account_id: id, occurred_at: d.beginning_of_day..d.end_of_day)
#         .where.not(account_balance_in_cents: nil)
#         .where.not(tp_id: nil)
#         .order(account_balance_in_cents: :desc)
#         .first
#     amt =
#       tx&.account_balance_in_cents ||
#         BalanceSnapshot.find_by(
#           obj_id: id,
#           obj_type: 'Account',
#           recorded_at: d.beginning_of_month..d.end_of_month
#         )&.current_balance || 0
#     daily_amounts << (amt * (0.001 / 365))
#     d += 1
#   end
#   messages << "Account: #{id} - #{daily_amounts.map { |v| v.round(2) }.inspect}"
#   accrued = (daily_amounts.sum / 100).round(2).to_f
#   accounts_owed_in_cents[id] = accrued if accrued != 0.0
# end

# internal_adjustments = []
# accounts_owed_in_cents.map do |account_id, interest_amount|
#   interest_amount_in_cents = (interest_amount * 100).to_i
#   account = Account.find(account_id)
#   ia =
#     InternalAdjustment.create(
#       creator: Admin.system_account,
#       from: InternalAccount.fees_account,
#       to: account,
#       code: 'interest_disbursement',
#       amount_in_cents: interest_amount_in_cents,
#       source: account,
#       idempotency_key: "interest-disbursement-#{account.id}-10-2021"
#     )
#   ia.process
#   internal_adjustments << ia
# end

# internal_adjustments.select { |ia| !ia.completed_processing? }
