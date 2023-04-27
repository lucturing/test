class RenameProfileLegalName < ActiveRecord::Migration[6.1]
  def change
    rename_column :profiles, :legal_first_name, :deprecated_legal_first_name
    Users::HeimdallBackfillJob.set(wait_until: 5.seconds.from_now).perform_later
  end
end
