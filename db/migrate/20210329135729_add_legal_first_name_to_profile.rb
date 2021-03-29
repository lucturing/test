class AddLegalFirstNameToProfile < ActiveRecord::Migration[6.0]
  def change
    add_column :profiles, :legal_first_name, :string
  end
end
