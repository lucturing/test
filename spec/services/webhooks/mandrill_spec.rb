# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Webhooks::Mandrill do
  let(:user) { create(:user) }
  let(:event) { {} }
  let(:params) { { 'mandrill_events' => [event].to_json } }
  let(:date_of_send) { Time.parse('2019-10-31 10:54:36 UTC') }
  let(:expected_date_of_send) { Time.at(date_of_send.to_i).iso8601 }
  let(:event_type) { 'open' }
  let(:tags) { %w[invite-partner] }
  let(:email_subject) { 'Mailer' }
  let(:click_target) { 'http://someurl.com' }
  let(:event) do
    {
      '_id' => '12345',
      'ts' => date_of_send.to_i,
      'event' => event_type,
      'url' => click_target,
      'ip' => '127.0.0.1',
      'msg' => {
        '_id' => 'thisid',
        'ts' => date_of_send.to_i,
        'email' => user.email,
        'sender' => 'advisor@askzeta.com',
        'subject' => email_subject,
        'smtp_events' => [{}],
        'opens' => [
          {
            'ts' => date_of_send.to_i,
            'ip' => '127.0.0.1',
            'location' => 'approximate geolocation',
            'ua' =>
              'a string representation of the OS, browser, etc for the open'
          }
        ],
        'clicks' => [{ 'ts' => date_of_send.to_i, 'url' => click_target }],
        'tags' => tags,
        'metadata' => [],
        'state' => 'sent',
        'subaccount' =>
          'the subaccount from which the message originated if no subaccount, its nil.',
        'diag' =>
          'for bounced and soft-bounced, its teh specific smtp response codes and bounce description',
        'bounce_description' =>
          'short description like bad_mailbox or invalid_domain',
        'template' => 'generic-template'
      }
    }
  end

  let(:record) do
    WebhookRecord.create(params: { mandrill_events: [event].to_json })
  end

  let(:subject) { described_class.new(record: record) }

  describe '#new' do
    it 'expects params as an argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    context 'unsupported event' do
      let(:event) { { 'event' => 'unsupported' } }

      it 'doesnt create any analytics events' do
        expect { subject.process }.to_not change(AnalyticsEvent, :count)
      end
    end

    describe 'open events' do
      it 'creates an analytics event with the correct arguments' do
        expect { subject.process }.to change(AnalyticsEvent, :count).by(1)
        ae = subject.analytics_events.last
        expect(ae.name).to eq 'email-open'
        expect(ae.target).to eq 'mixpanel'
        expect(ae.source).to eq 'email'
        expect(ae.pfm_identity).to eq user.reportable_identity
        expect(ae.data).to eq (
             {
               'name' => 'invite-partner',
               'sent_on' => expected_date_of_send,
               'ip' => '127.0.0.1',
               'subject' => email_subject
             }
           )
      end
      context 'multiple events' do
        before do
          single_open = {
            'ts' => date_of_send.to_i,
            'ip' => '127.0.0.1',
            'location' => 'approximate geolocation',
            'ua' =>
              'a string representation of the OS, browser, etc for the open'
          }
          event['msg']['opens'] = [single_open, single_open]
        end

        it 'creates multiple events if there are multiple opens' do
          expect { subject.process }.to change(AnalyticsEvent, :count).by(2)
        end
      end
    end
  end

  describe 'click events' do
    let(:event_type) { 'click' }

    it 'creates an analytics event with the correct arguments' do
      expect { subject.process }.to change(AnalyticsEvent, :count).by(1)
      ae = subject.analytics_events.last
      expect(ae.name).to eq 'email-click'
      expect(ae.target).to eq 'mixpanel'
      expect(ae.source).to eq 'email'
      expect(ae.pfm_identity).to eq user.reportable_identity
      expect(ae.data).to eq (
           {
             'name' => 'invite-partner',
             'sent_on' => expected_date_of_send,
             'ip' => '127.0.0.1',
             'subject' => email_subject,
             'click_target' => click_target
           }
         )
    end

    context 'multiple events' do
      before do
        single_click = {
          'ts' => date_of_send.to_i,
          'ip' => '127.0.0.1',
          'location' => 'approximate geolocation',
          'ua' => 'a string representation of the OS, browser, etc for the open'
        }
        event['msg']['clicks'] = [single_click, single_click]
      end

      it 'creates multiple events if there are multiple opens' do
        expect { subject.process }.to change(AnalyticsEvent, :count).by(2)
      end
    end
  end

  describe 'click events' do
    let(:event_type) { 'send' }

    it 'creates an analytics event with the correct arguments' do
      expect { subject.process }.to change(AnalyticsEvent, :count).by(1)
      ae = subject.analytics_events.last
      expect(ae.name).to eq 'email-received'
      expect(ae.target).to eq 'mixpanel'
      expect(ae.source).to eq 'email'
      expect(ae.pfm_identity).to eq user.reportable_identity
      expect(ae.data).to eq (
           {
             'name' => 'invite-partner',
             'sent_on' => expected_date_of_send,
             'ip' => '127.0.0.1',
             'subject' => email_subject
           }
         )
    end
  end
end
