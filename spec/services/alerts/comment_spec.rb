require 'rails_helper'
require 'support/shared_examples/an_alert_state_modifer'

RSpec.describe Alerts::Comment do
  let_it_be(:user) do
    create(
      :user,
      :with_partner,
      pfm_user: create(:pfm_user, first_name: 'Dave')
    )
  end
  let_it_be(:partner) { user.onboarding_partner }
  let_it_be(:conversation) { create(:conversation, subject: 'Family Goal') }
  let_it_be(:user_convo) do
    create(:user_conversation, conversation: conversation, user: user)
  end
  let_it_be(:partner_convo) do
    create(:user_conversation, conversation: conversation, user: partner)
  end
  let_it_be(:comment) do
    create(
      :comment,
      conversation: conversation,
      creator: user,
      body: 'I made dis'
    )
  end
  let_it_be(:event) do
    ActivityEvent.create(
      user: partner,
      event: 'new_comment',
      meta: {
        id: comment.id,
        async: true
      }
    )
  end

  let_it_be(:meta) { event.meta }

  it_behaves_like 'an alert state modifier', :dismiss do
    let(:timestamp_field) { :dismissed_at }
  end

  it_behaves_like 'an alert state modifier', :read do
    let(:timestamp_field) { :read_at }
  end

  it_behaves_like 'an alert state modifier', :action do
    let(:timestamp_field) { :actioned_at }
  end

  it_behaves_like 'an alert state modifier', :delete do
    let(:timestamp_field) { :deleted_at }
  end

  describe '#create_or_update' do
    let(:subject) do
      described_class.new(user: partner, comment: comment, meta: meta)
    end

    context 'this is an admin alert' do
      let_it_be(:conversation) { create(:conversation, subject: 'Your faces') }
      let_it_be(:admin) { create :admin }
      let_it_be(:comment) do
        create(
          :comment,
          conversation: conversation,
          creator: admin,
          body: 'I made dis'
        )
      end

      let_it_be(:event) do
        ActivityEvent.create(
          user: partner,
          event: 'new_admin_comment',
          meta: {
            id: comment.id,
            async: true
          }
        )
      end

      it 'creates an alert for the user' do
        expect { subject.create_or_update }.to change { Alert.count }
      end

      it 'has the expected attributes' do
        subject.create_or_update
        expect(subject.alert).to have_attributes(
          context: Alert.contexts[:actionable],
          user: partner,
          event: 'new_admin_comment',
          source: conversation,
          title: 'New 💌 from Zeta',
          subtitle: "Your faces\nI made dis",
          meta: meta
        )
      end

      context 'multiple messages' do
        let_it_be(:another_comment) do
          create(
            :comment,
            conversation: conversation,
            creator: admin,
            body: 'Another note'
          )
        end

        it 'has the expected attributes' do
          subject.create_or_update
          expect(subject.alert).to have_attributes(
            context: Alert.contexts[:actionable],
            user: partner,
            event: 'new_admin_comment',
            source: conversation,
            title: 'New 💌 from Zeta',
            subtitle: '2 new messages about Your faces',
            meta: meta
          )
        end
      end
    end

    context 'no alert for this conversation exists for today' do
      it 'creates an alert for the user' do
        expect { subject.create_or_update }.to change { Alert.count }
      end

      it 'has the expected attributes' do
        subject.create_or_update
        expect(subject.alert).to have_attributes(
          context: Alert.contexts[:actionable],
          user: partner,
          event: 'new_comment',
          source: conversation,
          title: 'New 💌 from Dave',
          subtitle: "Family Goal\nI made dis",
          meta: meta
        )
      end
    end

    context 'an alert for this conversation exists for today' do
      let_it_be(:existing) do
        create :alert,
               :actionable,
               title: 'lol',
               subtitle: 'ok',
               user: partner,
               event: event.event,
               meta: meta,
               source: conversation,
               dismissed_at: Time.current - 1.minute,
               actioned_at: Time.current - 1.minute,
               deleted_at: Time.current - 1.minute,
               read_at: Time.current - 1.minute,
               created_at: Time.current.beginning_of_day
      end

      it 'does not create a new alert' do
        expect { subject.create_or_update }.to_not change { Alert.count }
      end

      it 'updates the alert for the user and clears action timestamps' do
        expect { subject.create_or_update }.to change {
          existing
            .reload
            .slice(
              :title,
              :subtitle,
              :dismissed_at,
              :actioned_at,
              :deleted_at,
              :read_at
            )
            .symbolize_keys
        }.to(
          {
            title: 'New 💌 from Dave',
            subtitle: "Family Goal\nI made dis",
            dismissed_at: nil,
            actioned_at: nil,
            deleted_at: nil,
            read_at: nil
          }
        )
      end

      context 'multiple messages are unread' do
        let_it_be(:read_receipt) do
          create(:comment_read_receipt, comment: comment, user: partner)
        end
        let_it_be(:partner_comment) do
          create(
            :comment,
            conversation: conversation,
            creator: partner,
            body: 'Lol k'
          )
        end

        let_it_be(:new_comments) do
          create_list(
            :comment,
            2,
            conversation: conversation,
            creator: user,
            body: 'Also, I lurve u'
          )
        end

        it 'updates the alert for the user' do
          expect { subject.create_or_update }.to change {
            existing.reload.slice(:title, :subtitle).symbolize_keys
          }.to(
            {
              title: 'New 💌 from Dave',
              subtitle: '2 new messages about Family Goal'
            }
          )
        end
      end
    end

    context 'an alert for this conversation exists for a past date' do
      let_it_be(:existing) do
        create :alert,
               :actionable,
               title: 'lol',
               subtitle: 'ok',
               user: partner,
               event: event.event,
               meta: meta,
               source: conversation,
               created_at: 1.day.ago
      end

      it 'creates an alert for the user' do
        expect { subject.create_or_update }.to change { Alert.count }
      end

      it 'has the expected attributes' do
        subject.create_or_update
        expect(subject.alert).to have_attributes(
          context: Alert.contexts[:actionable],
          user: partner,
          event: 'new_comment',
          source: conversation,
          title: 'New 💌 from Dave',
          subtitle: "Family Goal\nI made dis",
          meta: meta
        )
      end
    end
  end
end
