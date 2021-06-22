class CreateFboPendingMigrations < ActiveRecord::Migration[6.1]
  def change
    create_table :fbo_pending_migrations do |t|
      t.belongs_to :user, index: true

      t.string :date_of_birth
      t.string :ssn_token
      t.string :ssn_last_4

      t.string :city
      t.string :state
      t.string :street_address_1
      t.string :street_address_2
      t.string :zipcode

      t.string :mailing_city
      t.string :mailing_state
      t.string :mailing_street_address_1
      t.string :mailing_street_address_2
      t.string :mailing_zipcode

      t.timestamps
    end
  end
end
