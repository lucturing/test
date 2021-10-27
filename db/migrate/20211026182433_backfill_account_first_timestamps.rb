class BackfillAccountFirstTimestamps < ActiveRecord::Migration[6.1]
  def up
    Account.all.map do |account|
      unless account.first_direct_deposit_at
        first_tx = account.trans.direct_deposit.order(:occurred_at).first
        account.update(first_direct_deposit_at: first_tx&.occurred_at)
      end

      unless account.first_transfer_scheduled_at
        first_xfer = Transfer.where(account: account, from_type: 'Counterparty').not_canceled.order(:created_at).first
        account.update(first_transfer_scheduled_at: first_xfer&.created_at)
      end
    end
  end

  def down
    # nothing
  end
end
