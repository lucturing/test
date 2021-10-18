class CreateMerchants < ActiveRecord::Migration[6.1]
  def change
    create_table :merchants do |t|
      t.string :external_id, null: false
      t.string :name, null: false
      t.string :mcc, null: false
      t.string :city
      t.string :state
      t.string :postal_code
      t.string :country

      t.timestamps
    end

    add_index :merchants, [:external_id, :mcc], unique: true
    add_index :merchants, :mcc
  end
end
