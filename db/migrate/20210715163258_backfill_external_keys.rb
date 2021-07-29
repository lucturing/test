class BackfillExternalKeys < ActiveRecord::Migration[6.1]
  def change
    Counterparty.includes(:account).all.find_each do |cp|
      next unless cp.tp_id && cp.account
      cp.external_keys.create!(
        client: cp.account.bank_client,
        scope: 'tp',
        token: cp.tp_id,
        source: cp
      )
    end
  end
end
