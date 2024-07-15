class BackfillPersonAppIdentities < ActiveRecord::Migration[7.0]
  def change
    PersonApplication.find_each do |pa|
      pa.update(identity_id: pa.user&.identity_id)
    end
  end
end
