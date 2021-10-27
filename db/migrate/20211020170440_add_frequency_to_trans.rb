class AddFrequencyToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :recurring_transfer_frequency, :string
  end
end
