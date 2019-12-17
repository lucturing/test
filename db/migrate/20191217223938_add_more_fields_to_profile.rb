class AddMoreFieldsToProfile < ActiveRecord::Migration[6.0]
  def change
    add_column :profiles, :occupation, :string
    add_column :profiles, :source_of_income, :string
    add_column :profiles, :individual_annual_income, :string
    add_column :profiles, :pay_frequency, :string
  end
end
