class AddHostingFieldsToTaxDocuments < ActiveRecord::Migration[7.0]
  def change
    add_column :tax_documents, :rehosted_at, :datetime
    add_column :tax_documents, :statement_id, :integer
  end
end
