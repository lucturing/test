class CreateBanks < ActiveRecord::Migration[6.1]
  def change
    create_table :banks do |t|
      t.string :name
      t.string :full_name
      t.string :street_address_1
      t.string :street_address_2
      t.string :city
      t.string :state_abbr
      t.string :postal_code

      t.timestamps
    end

    add_column :accounts, :bank_id, :integer
    add_index :accounts, :bank_id
  end
end
