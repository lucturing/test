class CreateMerchantCategoryCodes < ActiveRecord::Migration[7.0]
  def change
    create_table :merchant_category_codes do |t|
      t.string :code, null: false
      t.string :name, null: false
      t.boolean :physical_default_active, null: false, default: true
      t.boolean :virtual_default_active, null: false, default: true
      t.boolean :companion_default_active, null: false, default: true

      t.timestamps
    end

    add_index :merchant_category_codes, :code, unique: true
    add_index :merchant_category_codes, :companion_default_active
  end
end
