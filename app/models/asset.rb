# == Schema Information
#
# Table name: assets
#
#  id              :bigint           not null, primary key
#  cdn_short_url   :string
#  creator_type    :string
#  deleted_at      :datetime
#  deleted_by_type :string
#  format          :string
#  key             :string
#  note            :string
#  parent_type     :string
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  creator_id      :integer
#  deleted_by_id   :integer
#  parent_id       :integer
#
class Asset < ApplicationRecord
  VALID_PARENT_TYPES = %w[Profile Tran Team InfoChangeRequest Companion]

  belongs_to :parent, polymorphic: true
  belongs_to :creator, polymorphic: true
  belongs_to :deleted_by, polymorphic: true, optional: true
  has_many :comments

  enum format: { image: 'image', deleted: 'deleted' }

  scope :not_deleted, -> { where(deleted_at: nil) }

  after_create :handle_memory, if: :memory?

  def url(width: 700, height: 700, cdn: false, no_resize: false)
    return if key.blank? || deleted?
    SecureFiles::UserUpload.proxy_download_url(
      file_key: key,
      width: width,
      height: height,
      cdn: cdn,
      no_resize: no_resize
    )
  end

  def cdn_url(width: 700, height: 700)
    url(width: width, height: height, cdn: true, no_resize: true)
  end

  def memory?
    parent && parent_type == 'Tran'
  end

  def deleted?
    deleted_at.present?
  end

  def can_be_deleted_by?(user)
    if creator.is_a?(User) && user.is_a?(User) && creator_id == user.id
      return true
    end
    return false unless parent

    parent.is_a?(Tran) ? parent.account.user_ids.include?(user.id) : false
  end

  def handle_memory
    Assets::MemoryCreator.new(asset: self).process
  end
end
