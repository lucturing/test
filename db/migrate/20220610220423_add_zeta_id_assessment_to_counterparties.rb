class AddZetaIdAssessmentToCounterparties < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :zeta_identity_assessment, :string, null: false, default: 'unknown'
    add_index :counterparties, :zeta_identity_assessment
  end
end
