class BackfillAccountPersonApplications < ActiveRecord::Migration[6.1]
  def change
    # AccountApplication.all.find_each do |aa|
    #   PersonApplication.where(id: aa.attributes['person_application_ids']).map do |pa|
    #     aa.account_person_applications.create(person_application: pa)
    #   end
    # end
  end
end
