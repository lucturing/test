class AddAnniversaryToProfile < ActiveRecord::Migration[6.0]
  def change
    add_column :profiles, :anniversary, :date
  end
end
