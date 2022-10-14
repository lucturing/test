require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateComment do
  let(:account) { create(:account, :with_team) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:source) { create(:tran, account: account) }
  let(:args) do
    {
      source_id: source.id,
      source_type: source.class.to_s,
      body: 'This is my comment!',
      team_id: account.team.id
    }
  end

  before do
    allow_any_instance_of(Pusher::Client).to receive(:trigger).and_return true
  end

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(args)).to eq OpenStruct.new(
           comments: [],
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end
  end

  context 'with an authenticated user' do
    describe 'for a transaction with no existing conversation or comments' do
      it 'returns an error if the source could not be found' do
        expect(
          subject.resolve(
            { source_id: '1234', source_type: 'Tran', body: 'a comment' }
          )
        ).to eq OpenStruct.new(
             comments: [],
             errors: [
               {
                 path: %w[attributes sourceId],
                 message: 'could not be found for Tran'
               }
             ]
           )
      end

      it 'returns an error if the source cant be commented on by the user' do
        expect(source).to receive(:can_be_commented_on_by?).and_return false
        expect(Tran).to receive(:find_by).with(id: source.id).and_return source
        expect(
          subject.resolve(
            {
              source_id: source.id,
              source_type: source.class.to_s,
              body: 'a comment'
            }
          )
        ).to eq OpenStruct.new(
             comments: [],
             errors: [
               {
                 path: %w[attributes sourceType],
                 message: 'is not eligible for comments'
               }
             ]
           )
      end

      context 'when creating a comment for with a team ID' do
        let(:solo_team) { create :team, members: [user] }
        it "returns an error if the conversation's users & team's user don't overlap" do
          expect(
            subject.resolve(
              {
                user_ids: [user.id, partner.id],
                body: 'a comment',
                team_id: solo_team.id
              }
            )
          ).to eq OpenStruct.new(
               comments: [],
               errors: [
                 {
                   path: %w[attributes users],
                   message:
                     "must be all must be members of this conversation's team."
                 }
               ]
             )
        end
      end

      context 'with a link message & target' do
        it 'associates a team to the conversation if provided' do
          expect do
            expect(
              subject.resolve(
                {
                  source_id: source.id,
                  source_type: source.class.to_s,
                  body: 'a comment',
                  user_ids: [user.id, user.partner.id],
                  link_message: 'Migrate to FBO',
                  link_target: 'zeta:fbo_opt_in',
                  team_id: account.team.id
                }
              ).errors
            ).to eq []
          end.to change { Conversation.last&.team }.from(nil).to(account.team)
        end

        it 'creates a new conversation, associated comment, and link comment' do
          response =
            subject.resolve(
              {
                source_id: source.id,
                source_type: source.class.to_s,
                body: 'a comment',
                user_ids: [user.id, user.partner.id],
                link_message: 'Migrate to FBO',
                link_target: 'zeta:fbo_opt_in'
              }
            )

          expect(response.errors).to eq []
          expect(response.comments.first).to have_attributes(
            body: 'a comment',
            creator: user,
            conversation:
              an_object_having_attributes(
                chat_enabled: false,
                user_ids: [user.id, partner.id]
              )
          )

          expect(response.comments.second).to have_attributes(
            body: 'Migrate to FBO',
            creator: user,
            link_target: 'zeta:fbo_opt_in',
            conversation:
              an_object_having_attributes(
                chat_enabled: false,
                user_ids: [user.id, partner.id]
              )
          )
        end

        context 'missing message' do
          it 'returns an error' do
            response =
              subject.resolve(
                {
                  source_id: source.id,
                  source_type: source.class.to_s,
                  body: 'a comment',
                  user_ids: [user.id, user.partner.id],
                  link_target: 'zeta:fbo_opt_in'
                }
              )
            expect(response.errors).to eq [
                 {
                   message: 'cannot be blank when creating a link',
                   path: %w[attributes linkMessage]
                 }
               ]
          end

          context 'missing target' do
            it 'returns an error' do
              response =
                subject.resolve(
                  {
                    source_id: source.id,
                    source_type: source.class.to_s,
                    body: 'a comment',
                    user_ids:
                      a_collection_containing_exactly(user.id, user.partner.id),
                    link_message: 'oh hi'
                  }
                )
              expect(response.errors).to eq [
                   {
                     message: 'cannot be blank when creating a link',
                     path: %w[attributes linkTarget]
                   }
                 ]
            end
          end
        end
      end

      context 'without a mention' do
        it 'associates a team to the conversation if provided' do
          expect do
            expect(
              subject.resolve(
                {
                  source_id: source.id,
                  source_type: source.class.to_s,
                  body: 'a comment',
                  user_ids: [user.id, user.partner.id],
                  team_id: account.team.id
                }
              ).errors
            ).to eq []
          end.to change { Conversation.last&.team }.from(nil).to(account.team)
        end

        it 'creates a new conversation and associated comment' do
          response =
            subject.resolve(
              {
                source_id: source.id,
                source_type: source.class.to_s,
                body: 'a comment',
                user_ids: [user.id, user.partner.id]
              }
            )
          expect(response.errors).to eq []
          expect(response.comments[0].id).to_not eq nil
          expect(response.comments[0].body).to eq 'a comment'
          expect(response.comments[0].creator).to eq user
          expect(response.comments[0].conversation.chat_enabled).to eq false
          expect(response.comments[0].conversation.user_ids).to contain_exactly(
            user.id,
            partner.id
          )
        end
      end

      context 'with a mention' do
        it 'associates a team to the conversation if provided' do
          expect do
            expect(
              subject.resolve(
                {
                  source_id: source.id,
                  source_type: source.class.to_s,
                  body: "what is this @#{partner.first_name}",
                  user_ids: [user.id, user.partner.id],
                  team_id: account.team.id
                }
              ).errors
            ).to eq []
          end.to change { Conversation.last&.team }.from(nil).to(account.team)
        end

        it 'creates a new conversation and associated comment' do
          response =
            subject.resolve(
              {
                source_id: source.id,
                source_type: source.class.to_s,
                body: "what is this @#{partner.first_name}",
                user_ids: [user.id, user.partner.id]
              }
            )
          expect(response.errors).to eq []
          expect(response.comments[0].id).to_not eq nil
          expect(response.comments[0].creator).to eq user
          expect(response.comments[0].body).to eq "what is this @#{
               partner.first_name
             }"
          expect(response.comments[0].conversation.chat_enabled).to eq true
          expect(response.comments[0].conversation.user_ids).to eq [
               user.id,
               partner.id
             ]
        end
      end
    end

    describe 'for a source with an existing conversation, but no provided conversation_id' do
      let!(:conversation) { create(:conversation, source: source) }
      let!(:user_conversation) do
        conversation.user_conversations.create(user: user)
      end
      let!(:partner_conversation) do
        conversation.user_conversations.create(user: partner)
      end

      it 'associates a team to the conversation if provided' do
        expect do
          expect(
            subject.resolve(
              source_id: source.id,
              source_type: source.class.to_s,
              body: "what is this @#{partner.first_name}",
              team_id: account.team.id
            ).errors
          ).to eq []
        end.to change { conversation.reload.team }.from(nil).to(account.team)
      end

      it 'creates a comment for the existing conversation' do
        expect(conversation.comments.count).to eq 0
        response =
          subject.resolve(
            {
              source_id: source.id,
              source_type: source.class.to_s,
              body: "what is this @#{partner.first_name}"
            }
          )
        expect(conversation.reload.comments.count).to eq 1
      end

      it 'updates the chat_enabled setting if the body contains a mention' do
        expect(conversation.chat_enabled).to eq false
        subject.resolve(
          {
            source_id: source.id,
            source_type: source.class.to_s,
            body: "what is this @#{partner.first_name}"
          }
        )
        expect(conversation.reload.chat_enabled).to eq true
      end
    end

    describe 'for a source with an existing conversation and a provided conversation_id' do
      let!(:conversation) { create(:conversation, source: source) }
      let!(:user_conversation) do
        conversation.user_conversations.create(user: user)
      end
      let!(:partner_conversation) do
        conversation.user_conversations.create(user: partner)
      end

      it 'associates a team to the conversation if provided' do
        expect do
          expect(
            subject.resolve(
              source_id: source.id,
              source_type: source.class.to_s,
              body: "what is this @#{partner.first_name}",
              conversation_id: conversation.id,
              team_id: account.team.id
            ).errors
          ).to eq []
        end.to change { conversation.reload.team }.from(nil).to(account.team)
      end

      it 'creates a comment for the existing conversation' do
        expect(conversation.comments.count).to eq 0
        response =
          subject.resolve(
            {
              source_id: source.id,
              source_type: source.class.to_s,
              body: "what is this @#{partner.first_name}",
              conversation_id: conversation.id
            }
          )
        expect(conversation.reload.comments.count).to eq 1
      end

      it 'updates the chat_enabled setting if the body contains a mention' do
        expect(conversation.chat_enabled).to eq false
        response =
          subject.resolve(
            {
              source_id: source.id,
              source_type: source.class.to_s,
              body: "what is this @#{partner.first_name}",
              conversation_id: conversation.id
            }
          )
        expect(conversation.reload.chat_enabled).to eq true
      end

      it 'undeletes the user conversation if one of the users has deleted it' do
        partner_conversation.update(deleted_at: Time.now.utc)
        subject.resolve(
          {
            source_id: source.id,
            source_type: source.class.to_s,
            body: "what is this @#{partner.first_name}",
            conversation_id: conversation.id
          }
        )
        expect(partner_conversation.reload.deleted_at).to eq nil
      end
    end

    describe 'for an existing conversation with no provided source' do
      let!(:conversation) { create(:conversation, source: source) }
      let!(:user_conversation) do
        conversation.user_conversations.create(user: user)
      end
      let!(:partner_conversation) do
        conversation.user_conversations.create(user: partner)
      end

      it 'associates a team to the conversation if provided' do
        expect do
          expect(
            subject.resolve(
              body: "what is this @#{partner.first_name}",
              conversation_id: conversation.id,
              team_id: account.team.id
            ).errors
          ).to eq []
        end.to change { conversation.reload.team }.from(nil).to(account.team)
      end

      it 'creates the comment for the provided conversation' do
        expect(conversation.comments.count).to eq 0
        response =
          subject.resolve(
            {
              body: "what is this @#{partner.first_name}",
              conversation_id: conversation.id
            }
          )
        expect(conversation.reload.comments.count).to eq 1
        expect(response.comments[0].conversation.id).to eq conversation.id
      end

      it 'returns an error if the user is not part of the passed conversation' do
        response =
          described_class
            .new(
              object: nil,
              context: {
                current_user: create(:user)
              },
              field: nil
            )
            .resolve(
              {
                body: "what is this @#{partner.first_name}",
                conversation_id: conversation.id
              }
            )
        expect(response.comment).to eq nil
        expect(response.errors).to eq(
          [
            {
              path: %w[attributes user],
              message: 'cannot participate in the conversation'
            }
          ]
        )
        expect(conversation.reload.comments.count).to eq 0
      end

      it 'undeletes the user conversation if one of the users has deleted it' do
        partner_conversation.update(deleted_at: Time.now.utc)
        subject.resolve(
          {
            body: "what is this @#{partner.first_name}",
            conversation_id: conversation.id
          }
        )
        expect(partner_conversation.reload.deleted_at).to eq nil
      end
    end

    describe 'when no source or conversation is provided' do
      it 'creates a new conversation and the comment' do
        response = subject.resolve({ body: 'hi' })
        expect(response.errors).to eq []
        expect(response.comments[0].body).to eq 'hi'
        expect(response.comments[0].conversation.subject).to eq 'Hey...'
        expect(response.comments[0].conversation.chat_enabled).to eq true
        expect(response.comments[0].conversation.helpdesk).to eq false
      end
    end

    it 'associates a team to the conversation if provided' do
      expect do
        expect(
          subject.resolve(body: 'hihi', team_id: account.team.id).errors
        ).to eq []
      end.to change { Conversation.last&.team }.from(nil).to(account.team)
    end

    describe 'auto replies' do
      let(:conversation) { create(:conversation, source: source) }

      before { UserConversation.create(user: user, conversation: conversation) }

      it 'creates an auto-reply comment for a helpdesk convo but doesnt notify' do
        user.activity_events.delete_all
        response = subject.resolve({ body: 'hi', helpdesk: true })
        expect(response.comments.count).to eq 3
        cmt = response.comments.second
        expect(cmt.body).to eq "Thanks for your message #{
             user.first_name
           }! I'll get back to you within a business day or less. Meanwhile, you might find a quick answer in our frequently asked questions."
        expect(cmt.creator).to eq Admin.system_account
        expect(cmt.conversation).to eq response.comments.first.conversation
        expect(cmt.link_target).to eq nil
        cmt = response.comments.last
        expect(cmt.body).to eq 'See our FAQs'
        expect(cmt.creator).to eq Admin.system_account
        expect(cmt.conversation).to eq response.comments.first.conversation
        expect(cmt.link_target).to eq 'https://www.askzeta.com/help'
        expect(cmt.conversation.received_helpdesk_autoresponse).to_not eq nil
        expect(user.reload.activity_events.count).to eq 0
      end

      it 'creates an auto reply with the correct message for a legal name change request' do
        response =
          subject.resolve(
            { body: 'hi', helpdesk: true, subject: 'Legal Name Change' }
          )

        expect(response.comments.count).to eq 2
        cmt = response.comments.last
        expect(cmt.body).to eq <<~MSG
        Hi #{user.first_name}, for your security, we’ll need more information to change your legal name. **Please send us a photo of one of the following docs:**
        * Marriage certificate
        * Divorce papers
        * Court-issued name change document
        * Valid government ID
        MSG
        expect(cmt.creator).to eq Admin.system_account
        expect(cmt.conversation).to eq response.comments.first.conversation
        expect(cmt.link_target).to eq nil
      end

      it 'creates an auto reply with the correct message for an account closure request' do
        response =
          subject.resolve(
            {
              body: 'hi',
              helpdesk: true,
              subject: 'Close our Zeta Joint Card Account'
            }
          )
        expect(response.comments.count).to eq 2
        cmt = response.comments.second
        expect(
          cmt.body
        ).to eq "We're sorry to see you go. Be on the lookout here for next steps from us to help you close the account. Your concierge will reach out to assist within 1 business day.\n\nIn the meantime, here are some tips and suggestions to help make the account closure process go smoothly:\n    \n- To close the account, the balance must be at $0. If there are any funds still in the account, please transfer them out. \n    We will not be able to close the account until the balance has been brought to $0.\n    \n- Please let us know about your experience with us and why you’ve decided to close your account. \nIf there’s anything we can do to help you achieve your financial goals, we are all ears! We love receiving feedback - many of the features you have seen on your Joint Cards account came directly from our users.\n\nAgain, please keep the app installed and be on the look out for additional follow up from your Concierge here with next steps to close the account. Thanks! :)\n"
        expect(cmt.creator).to eq Admin.system_account
        expect(cmt.conversation).to eq response.comments.first.conversation
        expect(cmt.link_target).to eq nil
      end

      it 'doesnt auto-reply when the receieved_helpdesk_autoresponse flag is set' do
        conversation.update(received_helpdesk_autoresponse: Time.now.utc)

        response =
          subject.resolve(
            { body: 'hi', helpdesk: true, conversation_id: conversation.id }
          )
        expect(response.comments.count).to eq 1
        cmt = response.comments.last
        expect(cmt.body).to eq 'hi'
      end

      it 'doesnt auto-reply for a non-helpdesk convo' do
        response = subject.resolve({ body: 'hi', helpdesk: false })
        expect(response.comments.count).to eq 1
        cmt = response.comments.last
        expect(cmt.body).to eq 'hi'
      end

      it 'doesnt auto-reply for 24 hours if a conversation is started by an admin' do
        admin = create(:admin)
        convo =
          create(
            :conversation,
            helpdesk: true,
            code: Conversation::SUPPORT_CODE,
            subject: 'hi there'
          )
        comment =
          create(
            :comment,
            conversation: convo,
            creator: admin,
            body: 'hello from dog'
          )
        create(:user_conversation, conversation: convo, user: user)

        response =
          subject.resolve(
            { body: 'hi', helpdesk: false, conversation_id: convo.id }
          )
        expect(response.comments.length).to eq 1
        expect(response.comments.first.body).to eq 'hi'
      end

      it 'auto replies to the user after 24 hours if a conversation is started by an admin' do
        admin = create(:admin)
        convo =
          create(
            :conversation,
            helpdesk: true,
            code: Conversation::SUPPORT_CODE,
            created_at: 25.hours.ago,
            subject: 'Just saying hi'
          )
        comment =
          create(
            :comment,
            conversation: convo,
            creator: admin,
            body: 'hello from dog'
          )
        create(:user_conversation, conversation: convo, user: user)

        response =
          subject.resolve(
            { body: 'hi', helpdesk: false, conversation_id: convo.id }
          )
        expect(response.comments.count).to eq 3
        expect(response.comments.first.body).to eq 'hi'
        expect(response.comments.second.body).to eq "Thanks for your message #{
             user.first_name
           }! I'll get back to you within a business day or less. Meanwhile, you might find a quick answer in our frequently asked questions."
        expect(response.comments.second.creator).to eq Admin.system_account
        expect(response.comments.third.body).to eq 'See our FAQs'
        expect(response.comments.third.creator).to eq Admin.system_account
        expect(
          response.comments.third.link_target
        ).to eq 'https://www.askzeta.com/help'
        expect(
          response.comments.first.conversation.received_helpdesk_autoresponse
        ).to_not eq nil
      end
    end

    describe 'reopening a resolve convo' do
      it 'reopens a resolved convo' do
        convo =
          subject
            .resolve({ body: 'hi', helpdesk: true })
            .comments
            .first
            .conversation
        convo.update(resolved_at: Time.now.utc)
        subject.resolve({ body: 'hi again', conversation_id: convo.id })
        expect(convo.reload.resolved_at).to eq nil
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation createComment($input: CreateCommentInput!) {
          createComment(input: $input) {
            comments {
              id
              body
              createdAt
              strippedBody
              format
              asset {
                url
                type
              }
              conversation {
                id
                sourceId
                sourceType
                teamId
              }
              linkTarget
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    context 'image comment' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              source_id: source.id,
              source_type: source.class.to_s,
              body: '',
              team_id: account.team.id,
              asset: {
                key: 'dog.jpg',
                type: 'image'
              }
            }
          },
          context: {
            current_user: user
          }
        )
      end

      before do
        allow(SecureFiles::UserUpload).to receive(
          :proxy_download_url
        ) { |file_key:, width: nil, height: nil| "proxy/#{file_key}" }
      end

      it 'should return the expected response', :aggregate_failures do
        expect { response }.to change(Comment, :count).by(1)
        expect(response.data['errors']).to eq nil
        comment = response.data['createComment']['comments'][0]
        expect(comment['id']).to_not eq nil
        expect(comment['body']).to eq ''
        expect(comment['strippedBody']).to eq 'uploaded file'
        expect(comment['createdAt']).to be_a String
        expect(comment['format']).to eq 'asset'
        expect(comment['asset']).to eq(
          { 'type' => 'image', 'url' => 'proxy/dog.jpg' }
        )
        expect(DateTime.parse(comment['createdAt']).to_date).to eq Date.current
        expect(comment['linkTarget']).to eq nil
        expect(comment['conversation']['sourceId']).to eq source.id.to_s
        expect(comment['conversation']['sourceType']).to eq source.class.to_s
        expect(comment['conversation']['teamId']).to eq account.team.id.to_s
      end
    end

    context 'text comment' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              source_id: source.id,
              source_type: source.class.to_s,
              body: 'new name'
            }
          },
          context: {
            current_user: user
          }
        )
      end

      it 'should return the expected response' do
        expect { response }.to change(Comment, :count).by(1)
        expect(response.data['errors']).to eq nil
        comment = response.data['createComment']['comments'][0]
        expect(comment['id']).to_not eq nil
        expect(comment['body']).to eq 'new name'
        expect(comment['strippedBody']).to eq 'new name'
        expect(comment['createdAt']).to be_a String
        expect(comment['format']).to eq 'text'
        expect(comment['asset']).to eq({ 'type' => nil, 'url' => nil })
        expect(DateTime.parse(comment['createdAt']).to_date).to eq Date.current
        expect(comment['linkTarget']).to eq nil
        expect(comment['conversation']['sourceId']).to eq source.id.to_s
        expect(comment['conversation']['sourceType']).to eq source.class.to_s
      end
    end
  end
end
