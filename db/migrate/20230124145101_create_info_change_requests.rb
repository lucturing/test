class CreateInfoChangeRequests < ActiveRecord::Migration[6.1]
  def change
    create_table :info_change_requests do |t|
      t.references :user, null: false
      t.references :approved_by, null: true
      t.datetime :approved_at
      t.string :status, null: false, default: :pending
      t.string :admin_note

      t.date :date_of_birth
      t.string :legal_first_name
      t.string :ssn_token
      t.string :ssn_last_4

      t.string :street_address_1
      t.string :street_address_2
      t.string :zipcode
      t.string :city
      t.string :state

      t.string :mailing_street_address_1
      t.string :mailing_street_address_2
      t.string :mailing_city
      t.string :mailing_state
      t.string :mailing_zipcode

      t.timestamps
    end
  end
end
