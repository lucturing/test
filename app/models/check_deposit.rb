# == Schema Information
#
# Table name: check_deposits
#
#  id                    :bigint           not null, primary key
#  amount_in_cents       :integer          not null
#  back_image_file_name  :string
#  front_image_file_name :string
#  memo                  :string
#  os_name               :string
#  os_version            :string
#  submitted_at          :datetime
#  to_type               :string           not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  back_tp_file_id       :string
#  creator_id            :integer          not null
#  front_tp_file_id      :string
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

  def deposit_account
    if to_type == 'Account'
      to
    elsif to_type == 'Goal'
      to.primary_account
    else
      nil
    end
  end

  def deposit
    if tp_id.present?
      raise Exception.new("CheckDeposit #{id} has already been submitted")
    end

    Treasury::CheckDeposit.new.create(
      params: {
        account_id: deposit_account.tp_id,
        amount: '%2.f' % (amount_in_cents / 100),
        back_image_file_id: back_tp_file_id,
        front_image_file_id: front_tp_file_id,
        device: { os_name: os_name, os_version: os_version },
        person_id: creator.tp_person_id
      }
    )
  end
end
