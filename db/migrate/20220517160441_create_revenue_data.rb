class CreateRevenueData < ActiveRecord::Migration[6.1]
  def change
    create_table :revenue_data do |t|
      t.date :reporting_month, null: false
      t.integer :processing_volume_in_cents
      t.integer :gross_interchange_in_cents
      t.integer :net_interchange_in_cents
      t.integer :zeta_interchange_in_cents
      t.integer :interest_in_cents
      t.integer :offers_affiliate_revenue_in_cents
      t.integer :offers_conversion_count
      t.integer :offers_payout_price_in_cents

      t.timestamps
    end
    
    add_index :revenue_data, :reporting_month
  end
end
