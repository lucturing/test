# == Schema Information
#
# Table name: comments
#
#  id                          :bigint           not null, primary key
#  asset_deleted_at            :datetime
#  asset_key                   :string
#  asset_type                  :string
#  body                        :string           not null
#  comment_type                :string
#  creator_type                :string           not null
#  cx_feedback_text            :string
#  cx_rating                   :integer
#  deleted_at                  :datetime
#  flagged_for_sam             :boolean          default(FALSE), not null
#  format                      :string           default("text"), not null
#  link_target                 :string
#  receipt_verification_run_at :datetime
#  sam_processed_at            :datetime
#  sam_responded               :boolean          default(FALSE), not null
#  stripped_body               :string
#  user_rated_at               :datetime
#  user_rating                 :integer
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  asset_deleted_by_id         :integer
#  asset_id                    :integer
#  conversation_id             :integer
#  creator_id                  :integer          not null
#  deleted_by_id               :datetime
#  external_api_log_id         :integer
#
# Indexes
#
#  index_comments_on_asset_id                     (asset_id)
#  index_comments_on_comment_type                 (comment_type)
#  index_comments_on_conversation_id              (conversation_id)
#  index_comments_on_creator_type_and_creator_id  (creator_type,creator_id)
#  index_comments_on_deleted_at                   (deleted_at)
#
require 'redcarpet'
require 'redcarpet/render_strip'

class Comment < ApplicationRecord
  attr_accessor :skip_notifications, :skip_subscription_update

  belongs_to :creator, polymorphic: true, optional: true
  belongs_to :conversation
  belongs_to :asset, optional: true
  belongs_to :external_api_log, optional: true
  has_many :comment_read_receipts

  enum format: { link: 'link', text: 'text', asset: 'asset' }
  enum asset_type: {
         image: 'image',
         upload_in_progress: 'upload_in_progress',
         upload_failed: 'upload_failed',
         deleted: 'deleted'
       }

  scope :from_sam, -> { where(comment_type: %w[sam-no-feedback sam]) }

  after_commit :instrument_create, on: :create
  after_commit :instrument_update, on: :update
  after_save :touch_conversation
  after_create :send_notifications
  before_save :store_stripped_body
  before_validation :derive_format
  after_find :derive_format

  def creator_avatar_url(size: 120)
    if creator_type == 'User'
      creator.profile.avatar&.url(width: size, height: size)
    else
      nil
    end
  end

  def asset_url(width: nil, height: nil)
    return if asset_key.blank?
    SecureFiles::UserUpload.proxy_download_url(
      file_key: asset_key,
      width: width,
      height: height
    )
  end

  def store_stripped_body
    self.stripped_body =
      if asset_key.present?
        'uploaded file'
      else
        Redcarpet::Markdown
          .new(Redcarpet::Render::StripDown)
          .render(body)
          .gsub("\n", '')
      end
  end

  def derive_format
    assign_attributes(
      format:
        if link_target.present?
          'link'
        elsif asset_type.present? && asset_key.present?
          'asset'
        else
          'text'
        end
    )
  end

  def instrument_create
    return if skip_subscription_update
    PusherClient.new.trigger(
      channel: "private-conversation-#{conversation_id}",
      message: 'comment created'
    )
    conversation.user_ids.map do |user_id|
      PusherClient.new.trigger(
        channel: "private-conversations-#{user_id}",
        message: 'comment created'
      )
      Notifications::Event.instrument(
        Notifications::Event::COMMENT_CREATED,
        id: id,
        user_id: user_id
      )
    end
  end

  def instrument_update
    return if skip_subscription_update
    unless (
             saved_changes.keys & %w[
               asset_key
               asset_type
               body
               deleted_at
               format
               link_target
               stripped_body
               deleted_by_id
             ]
           ).present?
      return
    end
    PusherClient.new.trigger(
      channel: "private-conversation-#{conversation_id}",
      message: 'comment created'
    )
    conversation.user_ids.map do |user_id|
      PusherClient.new.trigger(
        channel: "private-conversations-#{user_id}",
        message: 'comment updated',
        data: {
          conversation_id: conversation_id
        }
      )
      Notifications::Event.instrument(
        Notifications::Event::COMMENT_UPDATED,
        id: id,
        user_id: user_id
      )
    end
  end

  def send_notifications
    return if skip_notifications
    if creator.is_a? Admin
      User
        .where(id: (conversation.user_ids.map(&:to_i) - [creator_id]))
        .map do |user|
          ActivityEvent.create(
            user: user,
            event: Activity::Conversations::NewAdminComment::EVENT,
            meta: {
              id: id,
              async: true,
              convo_id: conversation_id
            }
          )
        end
    else
      if conversation.chat_enabled || body.to_s.include?('@')
        User
          .where(id: (conversation.user_ids.map(&:to_i) - [creator_id]))
          .map do |user|
            ActivityEvent.create(
              user: user,
              event: Activity::Conversations::NewComment::EVENT,
              meta: {
                id: id,
                async: true,
                convo_id: conversation_id
              }
            )
          end
      end
    end
  end

  def source_id
    conversation&.source_id
  end

  def source_type
    conversation&.source_type
  end

  def touch_conversation
    conversation&.touch
  end

  def asset_deleted_by
    return nil unless asset_deleted_at
    Admin.find_by(id: asset_deleted_by_id)
  end
end
