class AddSsnToProfile < ActiveRecord::Migration[6.0]
  def change
    add_column :profiles, :ssn, :binary
    add_column :profiles, :ssn_key, :binary
    add_column :profiles, :ssn_iv, :binary
  end
end
