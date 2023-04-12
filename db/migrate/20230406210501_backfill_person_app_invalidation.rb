class BackfillPersonAppInvalidation < ActiveRecord::Migration[6.1]
  def change
    # Profile.where.not(address_updated_at: nil).find_each do |profile|
    #   profile.user.person_applications.where('submitted_at < ?', profile.address_updated_at).update_all(invalidated_at: profile.address_updated_at)
    # end
  end
end
