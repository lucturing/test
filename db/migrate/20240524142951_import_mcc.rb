require 'csv'
class ImportMcc < ActiveRecord::Migration[7.0]
  def change
    csv = CSV.parse(File.read("#{Rails.root}/lib/data/backfills/mcc_import.csv"))

    csv.map do |row|
      c_active = row[3].present?
      p_active = row[2].present?
      record = MerchantCategoryCode.find_by(code: row[0])
      record = MerchantCategoryCode.new(code: row[0]) unless record
      record.update(
        name: row[1],
        companion_default_active: c_active,
        physical_default_active: p_active,
        virtual_default_active: p_active
      )
    end
  end
end
