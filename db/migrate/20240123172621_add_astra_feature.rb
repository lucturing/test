class AddAstraFeature < ActiveRecord::Migration[7.0]
  def change
    add_column :banks, :astra, :boolean, null: false, default: false
    Bank.where(name: 'Piermont Bank').map{|b| b.update(astra: true)}
  end
end
