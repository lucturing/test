# == Schema Information
#
# Table name: documentation_requests
#
#  id                  :bigint           not null, primary key
#  completed_at        :datetime
#  docs_uploaded_at    :datetime
#  file_request_link   :string
#  internal_note       :string
#  reminder_sent_at    :datetime
#  requested_documents :text             default([]), is an Array
#  sent_at             :datetime
#  source_type         :string
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  companion_id        :integer
#  folder_id           :string
#  source_id           :bigint
#  user_id             :bigint           not null
#
# Indexes
#
#  index_documentation_requests_on_companion_id               (companion_id)
#  index_documentation_requests_on_source_type_and_source_id  (source_type,source_id) UNIQUE
#  index_documentation_requests_on_user_id                    (user_id)
#
require 'redcarpet'

class DocumentationRequest < ApplicationRecord
  belongs_to :user
  belongs_to :source, polymorphic: true, optional: true
  belongs_to :companion, optional: true

  def conversation
    source&.conversation
  rescue StandardError
    nil
  end

  def markdown_docs
    requested_documents.join('')
  end

  def html_docs
    Redcarpet::Markdown
      .new(Redcarpet::Render::HTML, hard_wrap: true)
      .render(markdown_docs)
  end

  def can_send_reminder?
    return false if reminder_sent_at? || completed? || docs_uploaded?

    user.present? && sent_at?
  end

  def can_send_followup_reminder?
    return false if !reminder_sent_at? || completed? || docs_uploaded?

    user.present? && sent_at?
  end

  def docs_uploaded?
    return true if docs_uploaded_at?

    (uploads_info.total_count > 0).tap do |has_docs|
      if has_docs
        update(
          completed_at: uploads_info.content_modified_at,
          docs_uploaded_at: uploads_info.content_modified_at
        )
      end
    end
  end

  def completed?
    return true if completed_at?

    if source.is_a?(PersonApplication)
      account_app = source.account_applications.last
      if account_app.blank? ||
         account_app.status != Treasury::Utils::MANUAL_REVIEW ||
         account_app.archived_at.present? || account_app&.account.present?
        update(completed_at: account_app.updated_at)
        true
      else
        false
      end
    else
      false
    end
  end

  private

  def uploads_info
    @uploads_info ||=
      if source.is_a?(PersonApplication)
        convo = Conversation.where(source:).first
        if convo
          uploads = convo.comments.where(creator_type: User.name).where.not(asset_key: nil)
          OpenStruct.new(total_count: uploads.count,
                         content_modified_at: uploads.maximum(:created_at),
                         items: uploads)
        else
          OpenStruct.new(total_count: 0)
        end
      else
        OpenStruct.new(total_count: 0)
      end
  end
end
