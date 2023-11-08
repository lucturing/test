class AddEcommerceToTraces < ActiveRecord::Migration[7.0]
  def change
    add_column :traces, :ecommerce, :boolean, default: false
  end
end
