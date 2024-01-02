class ConvertReleaseHoldOnToDatetime < ActiveRecord::Migration[7.0]
  def change
    add_column :trans, :scheduled_settlement_at, :datetime
    add_index :trans, :scheduled_settlement_at
  end
end
