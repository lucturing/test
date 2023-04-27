class CreatePlaidInstitutions < ActiveRecord::Migration[6.1]
  def change
    create_table :plaid_institutions do |t|
      t.string :external_id
      t.string :name
      t.text :logo_base64
      t.string :primary_color

      t.timestamps
    end
    add_index :plaid_institutions, :external_id, unique: true
  end
end
