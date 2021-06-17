class ChangeDefaultOnAccountApplications < ActiveRecord::Migration[6.1]
  def up
    AccountApplication.where(person_application_ids: nil).update_all(
      person_application_ids: []
    )
    change_column :account_applications,
                  :person_application_ids,
                  :text,
                  array: true, null: false, default: []
  end

  def down
    change_column :account_applications,
                  :person_application_ids,
                  :text,
                  array: true, null: true, default: nil
  end
end
