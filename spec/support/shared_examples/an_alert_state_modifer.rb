RSpec.shared_examples 'an alert state modifier' do |modifier_method|
  describe "##{modifier_method}" do
    let!(:alert) do
      create :alert,
             :actionable,
             title: 'New 💌 from Freddo',
             subtitle: "Family Goal\nI made dis",
             user: partner,
             event: event.event,
             meta: meta,
             source: conversation
    end

    before { Timecop.freeze(Time.current.beginning_of_minute) }
    after { Timecop.return }

    context 'partner has sent one message on this conversation' do
      it "marks the related alert #{modifier_method}" do
        expect { subject.send(modifier_method) }.to(
          change { alert.reload.send(timestamp_field) }.from(nil).to(
            Time.current
          )
        )
      end

      it 'does not change the related alerts copy' do
        expect { subject.send(modifier_method) }.to_not(
          change { alert.reload.slice(:title, :subtitle) }
        )
      end
    end

    context 'partner has sent multiple messages today on this conversation' do
      let!(:another_comment) do
        create(
          :comment,
          conversation: conversation,
          creator: user,
          body: 'u r a qt',
          created_at: Time.current - 2.minutes
        )
      end

      it "marks the related alert #{modifier_method}" do
        expect { subject.send(modifier_method) }.to(
          change { alert.reload.send(timestamp_field) }.from(nil).to(
            Time.current
          )
        )
      end

      it 'replaces the related alerts copy' do
        expect { subject.send(modifier_method) }.to(
          change { alert.reload.slice(:subtitle) }.to(
            { 'subtitle' => '2 messages about Family Goal' }
          )
        )
      end
    end

    context 'partner has sent multiple messages last week on this conversation' do
      let(:old_alert_1) do
        create(
          :alert,
          :actionable,
          title: 'New 💌 from Freddo',
          subtitle: '2 messages about a thing',
          user: partner,
          event: event.event,
          meta: meta,
          source: conversation,
          created_at: Time.current - 2.days
        )
      end

      let(:old_alert_2) do
        create :alert,
               :actionable,
               title: 'New 💌 from Freddo',
               subtitle: "Family Goal\nbeep",
               user: partner,
               event: event.event,
               meta: meta,
               source: conversation,
               created_at: Time.current - 1.day
      end

      let!(:other_comments) do
        create_list(
          :comment,
          3,
          conversation: conversation,
          creator: user,
          body: 'beep',
          created_at: Time.current - 1.day
        )
      end

      it "marks all of this users alerts #{
           modifier_method
         } for this conversation" do
        expect { subject.send(modifier_method) }.to(
          change do
            [old_alert_1, old_alert_2, alert].map do |a|
              a.reload.send(timestamp_field)
            end
          end.from([nil, nil, nil]).to(
            [Time.current, Time.current, Time.current]
          )
        )
      end

      it 'doesnt replace the related alerts copy' do
        expect { subject.send(modifier_method) }.to_not(
          change { alert.reload.slice(:subtitle) }
        )
      end

      context 'multiple messages today as well' do
        let!(:another_comment) do
          create(
            :comment,
            conversation: conversation,
            creator: user,
            body: 'u r a qt',
            created_at: Time.current - 2.minutes
          )
        end

        it 'replaces the related alerts copy' do
          expect { subject.send(modifier_method) }.to(
            change { alert.reload.slice(:subtitle) }.from(
              { 'subtitle' => "Family Goal\nI made dis" }
            ).to({ 'subtitle' => '2 messages about Family Goal' })
          )
        end
      end
    end
  end
end
