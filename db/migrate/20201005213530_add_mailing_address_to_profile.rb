class AddMailingAddressToProfile < ActiveRecord::Migration[6.0]
  def change
    add_column :profiles, :mailing_street_address_1, :string
    add_column :profiles, :mailing_street_address_2, :string
    add_column :profiles, :mailing_city, :string
    add_column :profiles, :mailing_state, :string
    add_column :profiles, :mailing_zipcode, :string
  end
end
