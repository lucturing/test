class BackfillLastTransactionAtOnCards < ActiveRecord::Migration[6.1]
  def change
    Card.active.find_each do |c|
      c.update(
        last_transaction_at:
          Tran.where(card: c).order(:occurred_at).last&.occurred_at
      )
    end
  end
end
