class CreateCompanions < ActiveRecord::Migration[7.0]
  def change
    create_table :companions do |t|
      t.string :first_name, null: false
      t.string :last_name, null: false
      t.string :phone_number, null: false
      t.string :email, null: false
      t.integer :account_id, null: false
      t.integer :host_user_id, null: false
      t.string :identity_id, null: false
      t.date :date_of_birth, null: false
      t.string :external_id
      t.string :ssn_token
      t.string :ssn_last_4
      t.string :street_address_1, null: false
      t.string :street_address_2
      t.string :city, null: false
      t.string :state, null: false
      t.string :zipcode, null: false
      t.string :mailing_street_address_1, null: false
      t.string :mailing_street_address_2
      t.string :mailing_city, null: false
      t.string :mailing_state, null: false
      t.string :mailing_zipcode, null: false
      t.datetime :deleted_at
      t.integer :deleter_id
      t.string :deleter_type

      t.timestamps
    end

    add_index :companions, [:email, :phone_number]
    add_index :companions, :account_id
    add_index :companions, :identity_id
    add_index :companions, :external_id
    add_index :companions, :deleted_at
  end
end
