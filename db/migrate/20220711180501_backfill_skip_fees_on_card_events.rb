class BackfillSkipFeesOnCardEvents < ActiveRecord::Migration[6.1]
  def change
    CardEvent.update_all(skip_fees: true)
  end
end
