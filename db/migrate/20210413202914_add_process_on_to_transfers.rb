class AddProcessOnToTransfers < ActiveRecord::Migration[6.1]
  def up
    add_column :transfers, :process_on, :date
    add_index :transfers, :process_on
    change_column :transfers, :completion_estimate, :date
    Transfer.update_all('process_on = process_at::DATE')

    remove_column :transfers, :process_at, :datetime
  end

  def down
    remove_column :transfers, :process_on, :date, index: true
    change_column :transfers, :completion_estimate, :datetime

    add_column :transfers, :process_at, :datetime
  end
end
