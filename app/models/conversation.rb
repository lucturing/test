# == Schema Information
#
# Table name: conversations
#
#  id                             :bigint           not null, primary key
#  chat_enabled                   :boolean          default(FALSE), not null
#  code                           :string           default("general"), not null
#  deleted_at                     :datetime
#  helpdesk                       :boolean          default(FALSE)
#  helpdesk_status                :string           default("pending"), not null
#  is_welcome                     :boolean          default(FALSE)
#  label                          :string
#  product_raised                 :boolean          default(FALSE), not null
#  received_helpdesk_autoresponse :datetime
#  reminder_date                  :date
#  resolved_at                    :datetime
#  sam_disabled_at                :datetime
#  source_type                    :string
#  status                         :string           default("unread"), not null
#  subject                        :text
#  sublabel                       :string
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#  assigned_admin_id              :integer
#  resolved_by_id                 :integer
#  source_id                      :integer
#  team_id                        :bigint
#
# Indexes
#
#  index_conversations_on_assigned_admin_id          (assigned_admin_id)
#  index_conversations_on_chat_enabled               (chat_enabled)
#  index_conversations_on_code                       (code)
#  index_conversations_on_deleted_at                 (deleted_at)
#  index_conversations_on_helpdesk                   (helpdesk)
#  index_conversations_on_helpdesk_status            (helpdesk_status)
#  index_conversations_on_label                      (label)
#  index_conversations_on_product_raised             (product_raised)
#  index_conversations_on_reminder_date              (reminder_date)
#  index_conversations_on_reminder_date_and_status   (reminder_date,status)
#  index_conversations_on_resolved_at                (resolved_at)
#  index_conversations_on_resolved_by_id             (resolved_by_id)
#  index_conversations_on_source_type_and_source_id  (source_type,source_id)
#  index_conversations_on_status                     (status)
#  index_conversations_on_team_id                    (team_id)
#

class Conversation < ApplicationRecord
  RADIUS_TZ = 'Eastern Time (US & Canada)'

  GENERAL_CODE = 'general'
  SUPPORT_CODE = 'support'
  PRODUCT_CODE = 'product'

  LOCKED_CODE = 'locked'
  LOCKED_SUBJECT = 'LOCKED ACCOUNT'

  enum status: {
         :read => 'read',
         :unread => 'unread',
         'in progress unread' => 'in progress unread',
         'waiting on cx' => 'waiting on cx',
         'waiting on eng' => 'waiting on eng',
         'waiting on prod' => 'waiting on prod',
         'waiting on user' => 'waiting on user',
         'waiting on lendingclub' => 'waiting on lendingclub',
         'waiting on treasury prime' => 'waiting on treasury prime',
         'waiting on piermont' => 'waiting on piermont',
         'waiting on plaid' => 'waiting on plaid',
         :closed => 'closed',
         'pending closure' => 'pending closure',
         'tp responded' => 'tp responded',
         'escalated triage' => 'escalated triage',
         'escalated fraud' => 'escalated fraud',
         'reminder' => 'reminder'
       }

  belongs_to :source, polymorphic: true, optional: true
  belongs_to :team, optional: true
  has_many :comments
  has_many :user_conversations
  has_many :users, through: :user_conversations
  has_many :admin_notes, as: :source
  has_many :cx_emails
  has_many :cx_complaints
  has_many :status_change_logs
  has_many :conversation_category_conversations
  has_many :conversation_categories,
           through: :conversation_category_conversations
  belongs_to :assigned_admin, optional: true, class_name: 'Admin'

  scope :for_helpdesk, -> { where(helpdesk: true) }
  scope :for_chat, -> { where(chat_enabled: true) }

  before_commit :ensure_code_is_set
  validate :users_are_on_right_team

  def ensure_code_is_set
    self.code = LOCKED_CODE if subject == LOCKED_SUBJECT
  end

  def user_ids
    user_conversations.map(&:user_id)
  end

  def most_relevant_account
    @most_relevant_account ||=
      team&.accounts&.open&.first ||
        ::Account
          .open
          .joins(:account_ownerships)
          .where(account_ownerships: { user_id: user_ids })
          .order(created_at: :asc)
          .having('count(account_ownerships.id) >= ?', user_ids.count)
          .group('accounts.id')
          .first
  end

  def reopen!
    self.resolved_at = nil
    self.resolved_by_id = nil
    self.helpdesk_status = assigned_admin_id.present? ? 'assigned' : 'pending'
    self.save
  end

  def stringified_chat_log
    comments
      .order(created_at: :asc)
      .map do |comment|
        "#{
          comment.created_at.in_time_zone(RADIUS_TZ).strftime('%m/%d/%Y %r %z')
        }\n#{comment.creator.full_name}: #{comment.body}"
      end
      .join("\n\n")
  end

  def stringified_email_log
    cx_emails
      .order(created_at: :desc)
      .map do |email|
        "#{
          email.created_at.in_time_zone(RADIUS_TZ).strftime('%m/%d/%Y %r %z')
        }\n#{email.from}: #{email.content}"
      end
      .join("\n\n")
  end

  def first_email(email: nil)
    @first_email ||=
      if email
        cx_emails.where(to: email).order(:created_at).first ||
          cx_emails.where(from: email).order(:created_at).first
      else
        cx_emails.order(:created_at).first
      end
  end

  def admin_last_response_at
    comments
      .where(creator_type: 'Admin')
      .where.not(comment_type: %w[sam-no-feedback sam])
      .maximum(:created_at)
  end

  def user_names
    users.map(&:full_name).join(' & ')
  end

  def users_are_on_right_team
    return unless team_id.present?

    if users.any? { |u| !u.team_ids.include?(team_id) }
      errors.add(
        :users,
        message: "must be all must be members of this conversation's team."
      )
    end
  end
end
