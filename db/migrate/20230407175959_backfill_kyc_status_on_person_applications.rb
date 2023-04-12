class BackfillKycStatusOnPersonApplications < ActiveRecord::Migration[6.1]
  def change
    # AccountApplication.where(status: 'approved').find_each do |aa|
    #   aa.person_applications.update_all(kyc_status: 'approved', kyced_at: aa.created_at)
    # end
    # AccountApplication.where(status: 'manual_review').find_each do |aa|
    #   aa.person_applications.update_all(kyc_status: 'manual_review', kyced_at: aa.created_at)
    # end
    # AccountApplication.where(status: 'rejected').find_each do |aa|
    #   aa.person_applications.update_all(kyc_status: 'denied', kyced_at: aa.created_at)
    # end
  end
end
