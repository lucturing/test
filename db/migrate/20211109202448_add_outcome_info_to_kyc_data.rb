class AddOutcomeInfoToKycData < ActiveRecord::Migration[6.1]
  def change
    add_column :kyc_data, :outcome, :string
    add_column :kyc_data, :outcome_reasons, :text, array: true, default: []
  end
end
