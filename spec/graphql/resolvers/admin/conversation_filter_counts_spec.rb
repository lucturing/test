require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::ConversationFilterCounts do
  let!(:user) { create(:user) }
  let!(:user2) { create(:user) }
  let!(:admin) { create(:admin) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:resolve) { subject.resolve }

  STATUSES = [
    'unread',
    'waiting on user',
    'waiting on cx',
    'escalated fraud',
    'escalated triage',
    'waiting on prod',
    'waiting on plaid',
    'waiting on treasury prime',
    'waiting on piermont',
    'tp responded'
  ]

  let!(:convo) do
    create(
      :conversation,
      helpdesk: true,
      code: Conversation::SUPPORT_CODE,
      status: 'unread'
    )
  end

  let!(:convo2) do
    create(
      :conversation,
      helpdesk: true,
      code: Conversation::SUPPORT_CODE,
      status: 'waiting on user'
    )
  end

  let!(:convos) do
    STATUSES.map do |status, idx|
      create(
        :conversation,
        status: status,
        helpdesk: true,
        code: Conversation::SUPPORT_CODE
      )
    end
  end

  context 'without an authenticated admin' do
    let(:ctx) { { current_admin: nil } }

    it 'returns nil' do
      expect(resolve).to eq nil
    end
  end

  context 'with an authenticated admin' do
    convos = ::Conversation.where(helpdesk: true)

    it 'returns the counts of each conversation status' do
      expect(resolve).to eq [
           {
             title: 'Unread',
             count:
               ::Conversation.where(
                 helpdesk: true,
                 status: 'unread',
                 code: [
                   ::Conversation::SUPPORT_CODE,
                   ::Conversation::LOCKED_CODE
                 ]
               ).count,
             filterable_value: 'unread'
           },
           {
             title: 'Waiting on User',
             count: convos.waiting_on_user.count,
             filterable_value: 'waiting on user'
           },
           {
             title: 'Waiting on CX',
             count: convos.waiting_on_cx.count,
             filterable_value: 'waiting on cx'
           },
           {
             title: 'Escalated',
             count:
               convos.escalated_triage.count + convos.escalated_fraud.count,
             filterable_value: 'escalated'
           },
           {
             title: 'Waiting on Product',
             count: convos.waiting_on_prod.count,
             filterable_value: 'waiting on prod'
           },
           {
             title: 'Waiting on Plaid',
             count: convos.waiting_on_plaid.count,
             filterable_value: 'waiting on plaid'
           },
           {
             title: 'Waiting on TP',
             count: convos.waiting_on_treasury_prime.count,
             filterable_value: 'waiting on treasury prime'
           },
           {
             title: 'Waiting on PM',
             count: convos.waiting_on_piermont.count,
             filterable_value: 'waiting on piermont'
           },
           {
             title: 'TP Responded',
             count: convos.tp_responded.count,
             filterable_value: 'tp responded'
           },
           {
             title: 'Reminders',
             filterable_value: 'reminder',
             count: convos.reminder.count
           }
         ]
    end
  end
end
