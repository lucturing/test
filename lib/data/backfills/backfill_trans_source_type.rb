Account.all.map do |a|
  t_data =
    Accounts::TransactionsFetcher
      .new(account: a)
      .fetch(from: 2.months.ago.beginning_of_month, to: Date.current)
  t_data.map do |info|
    next unless info['id']
    tx = a.trans.find_by(tp_id: info['id'])
    next unless tx
    tx.update(type_source: info['type_source'])
  end
end
