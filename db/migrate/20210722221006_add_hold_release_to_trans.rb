class AddHoldReleaseToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :hold_released_at, :datetime
    add_column :trans, :release_hold_on, :date
    add_index :trans, :release_hold_on
  end
end
