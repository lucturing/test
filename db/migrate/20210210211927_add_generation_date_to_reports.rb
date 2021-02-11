class AddGenerationDateToReports < ActiveRecord::Migration[6.0]
  def change
    add_column :reports, :generation_date, :datetime
    add_index :reports, :generation_date
  end
end
