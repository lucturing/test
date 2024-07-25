class AddEligibleFeeTypeToTrace < ActiveRecord::Migration[7.0]
  def change
    add_column :traces, :eligible_fee_type, :string, index: true
  end
end
