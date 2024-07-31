class AddAtmFeeToTraces < ActiveRecord::Migration[7.0]
  def change
    add_column :traces, :atm_network_fee_in_cents, :integer
    add_column :traces,
               :credit_processed_at,
               :datetime,
               index: true
  end
end
