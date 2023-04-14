account = Account.find 11_057
transaction_name_matcher = 'City Of Safford Ccd'

trans = account.trans.where('name ILIKE ?', "%#{transaction_name_matcher}%")
enrichment = Transactions::Bureau.new.enrich(data: trans)
enrichment.data.map do |t_data|
  next unless t_data && t_data.id
  to_update = trans.select { |tx| tx.id.to_i == t_data.id.to_i }.first
  next unless to_update

  to_update.update(direct_deposit: t_data.dd_payroll)
end

mgr =
  Tiers::Manager.new(
    tier: 'direct_deposit',
    obj: account,
    opts: {
      tran_id: trans.last.id
    }
  )
mgr.process
