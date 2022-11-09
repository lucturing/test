# cirs = []
# [USER_IDS_GO_HERE].map do |id|
#   u = User.find(id)
#   account = u.accounts.fbo.open.first
#   cirs <<
#     Cards::IssuanceRecorder.new(
#       user: u,
#       account: account,
#       skip_notifications: true,
#       card_product: CardProduct.default_physical(bank_client: account.bank_client, account_type: account.account_type),
#       skip_auto_enqueue: true,
#       override_active_check: true
#     ).issue_new_card
# end

# cirs.map do |cir|
#   Cards::Issuer.new(card_issue_record: cir, override_active_check: true).process
# end

# cirs.select{|cir| cir.card.nil?}
