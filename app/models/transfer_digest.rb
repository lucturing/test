# == Schema Information
#
# Table name: transfer_digests
#
#  id           :bigint           not null, primary key
#  delivered_at :datetime
#  obj_ids      :text             default([]), not null, is an Array
#  process_date :date             not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  user_id      :bigint           not null
#
# Indexes
#
#  index_transfer_digests_on_user_id                   (user_id)
#  index_transfer_digests_on_user_id_and_process_date  (user_id,process_date) UNIQUE
#
class TransferDigest < ApplicationRecord
  belongs_to :user

  scope :undelivered, -> { where(delivered_at: nil) }

  def self.enqueue_ready_for_delivery
    undelivered
      .where(process_date: Date.current)
      .pluck(:id)
      .map { |id| Mailers::TransferDigestMailerJob.perform_later(id: id) }
  end

  def transfers
    @transfers ||= Transfer.where(id: obj_ids, creator: user).not_canceled
  end

  def deliver
    return false if delivered_at
    TransferMailer.digest(digest: self).deliver if transfers.present?
    update(delivered_at: Time.now.utc)
  end
end
