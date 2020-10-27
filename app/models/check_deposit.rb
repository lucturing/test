# == Schema Information
#
# Table name: check_deposits
#
#  id                    :bigint           not null, primary key
#  amount_in_cents       :integer          not null
#  back_image_file_name  :string
#  front_image_file_name :string
#  memo                  :string
#  submitted_at          :datetime
#  to_type               :string           not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  creator_id            :integer          not null
#  to_id                 :integer          not null
#  tp_id                 :string
#
# Indexes
#
#  index_check_deposits_on_creator_id         (creator_id)
#  index_check_deposits_on_to_id_and_to_type  (to_id,to_type)
#  index_check_deposits_on_tp_id              (tp_id) UNIQUE
#
class CheckDeposit < ApplicationRecord
  belongs_to :creator, class_name: 'User'
  belongs_to :to, polymorphic: true

  validates :amount_in_cents, :to_type, :to_id, :creator_id, presence: true

  def back_image_url
    SecureFiles::CheckImageUploader.get_url_for(back_image_file_name)
  end

  def front_image_url
    SecureFiles::CheckImageUploader.get_url_for(front_image_file_name)
  end
end
