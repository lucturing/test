class AddRiskInfoToTransfers < ActiveRecord::Migration[6.1]
  def change
    create_table :risk_assessments do |t|
      t.integer :nsf_score
      t.text :reason_codes, array: true, default: []
      t.string :reason
      t.references :transfer

      t.timestamps
    end
  end
end
