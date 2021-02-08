class BackfillTransactionAppearedAt < ActiveRecord::Migration[6.0]
  def change
    Transfer.all.map do |xfer|
      if xfer.trans.present?
        xfer.update(transaction_appeared_at: xfer.trans.first.created_at)
      end
    end
  end
end
