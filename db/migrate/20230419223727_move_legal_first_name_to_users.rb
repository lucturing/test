class MoveLegalFirstNameToUsers < ActiveRecord::Migration[6.1]
  def change
    add_column :users, :legal_first_name, :string
  end
end
