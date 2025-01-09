class CreateTaxDocuments < ActiveRecord::Migration[7.0]
  def change
    create_table :tax_documents do |t|
      t.integer :year, null: false
      t.integer :account_id, null: false
      t.string :document_type, null: false, default: '1099'
      t.string :external_id
      t.string :external_status
      t.datetime :requested_at
      t.datetime :ready_at
      t.datetime :deleted_at
      t.boolean :is_correction, null: false, default: false
      t.integer :original_tax_document_id

      t.timestamps
    end

    add_index :tax_documents, %i[account_id year]
  end
end
