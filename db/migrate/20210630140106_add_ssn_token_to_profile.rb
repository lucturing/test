class AddSsnTokenToProfile < ActiveRecord::Migration[6.1]
  def change
    add_column :profiles, :ssn_token, :string
  end
end
