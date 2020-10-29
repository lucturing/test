class PopulateBillInfoForAll < ActiveRecord::Migration[6.0]
  def change
    Relationship.all.map(&:generate_bill_info_initial_state)
  end
end
