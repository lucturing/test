class AddDataEnrichmentToTrans < ActiveRecord::Migration[6.0]
  def change
    add_column :trans, :category, :string, null: false, default: 'other expense'
    add_column :trans,
               :original_category,
               :string,
               null: false, default: 'other expense'
    add_column :trans, :original_name, :string
    add_column :trans, :vendor_matcher_id, :integer
    add_index :trans, :category
    add_index :trans, :vendor_matcher_id
  end
end
