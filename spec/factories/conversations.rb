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

FactoryBot.define do
  factory :conversation do
    transient { participants { [] } }
    trait :unanswered_cx do
      helpdesk { true }
      code { Conversation::SUPPORT_CODE }
      subject { 'Hey...' }

      after(:create) do |conversation|
        create(
          :comment,
          conversation: conversation,
          creator: conversation.users.first,
          body: 'How much macaroni can i buy today'
        )
      end
    end

    trait :with_cx do
      assigned_admin { create(:admin) }
      users { create_list(:user, 2) }
      helpdesk { true }
      code { Conversation::SUPPORT_CODE }
      subject { 'Hey...' }

      after(:create) do |conversation|
        create(
          :comment,
          conversation: conversation,
          creator: conversation.users.first,
          body: 'I need help with my cat'
        )
        create(
          :comment,
          conversation: conversation,
          creator: conversation.assigned_admin,
          body: 'I can help you with that'
        )
        create(
          :comment,
          conversation: conversation,
          creator: conversation.users.last,
          body: 'Thanks! I also have questions about my dog'
        )
        create(
          :comment,
          conversation: conversation,
          creator: conversation.assigned_admin,
          body: 'I can help you with that too'
        )
      end
    end

    after(:create) do |conversation, evaluator|
      if evaluator.participants.present?
        evaluator.participants.each do |participant|
          create(
            :user_conversation,
            user: participant,
            conversation: conversation
          )
        end
      end
    end
  end
end
