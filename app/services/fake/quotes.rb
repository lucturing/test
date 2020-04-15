module Fake
  class Quotes

    def run
      all.map do |q|
        begin
          Quote.create(title: q[:title], author: q[:author])
        rescue ActiveRecord::RecordNotUnique
          next
        end
      end
    end

    def rand
      all.sample
    end

    def all
      [
        { title: "You had me at Hello", author: 'Jerry Maguire' },
        { title: "It’s like the whole universe existed just to bring us together.", author: 'Serendipity' },
        { title: "We love the things we love for what they are.", author: 'Robert Frost' },
        { title: "I love you because the entire universe conspired to help me find you.", author: 'The Alchemist' },
        { title: "We loved with a love that was more than love.", author: 'Edgar Allen Poe' },
        { title: "In the end, the love you take is equal to the love you make.", author: 'Paul McCartney' },
        { title: "One love, one heart, one destiny.", author: 'Robert Marley' },
        { title: "There is always some madness in love.", author: 'Friedrich Nietzsche' },
        { title: "Love is a friendship set to music.", author: 'Joseph Campbell' },
        { title: "Love is too small a word to describe how I feel about you", author: 'The Flash' },
        { title: "My love don't cost a thing", author: 'JLo' },
        { title: "I love you because the entire universe conspired to help me find you.", author: 'The Alchemist' },
        { title: "I got my mind on my money and money on my mind.", author: ' Snoop Dogg' },
        { title: "Love conquers all things except poverty and toothache.", author: 'Mae West' },
        { title: "A real relationship is two imperfect people unwilling to give up on each other.", author: 'Unknown' },
        { title: "But I need access to more money to bring beautiful ideas to the world.", author: 'Kanye' },
        { title: "She couldn’t afford a car so she named her daughter Alexis.", author: 'Kanye' },
        { title: "My total net worth is $500 and a microwave.", author: 'Overheard NYC' },
        { title: "What we fear doing most is usually what we most need to do.", author: 'Tim Ferriss' },
        { title: "Don’t let making a living prevent you from making a life.", author: 'John Wooden' },
        { title: "A nickel ain't worth a dime anymore.", author: 'Yogi Berra' },
        { title: "Money is a terrible master but an excellent servant.", author: 'P.T. Barnum' },
        { title: "Don't tell me what you value, show me your budget and I'll tell you what you value.", author: 'Joe Biden' },
        { title: "It takes as much energy to wish as it does to plan.", author: 'Eleanor Roosevelt' },
        { title: "My formula for success is rise early, work late and strike oil.", author: 'JP Getty' },
        { title: "Bills travel through the mail at twice the speed of checks.", author: 'Steven Wright' },
        { title: "My mission in life is not merely to survive but to thrive.", author: 'Maya Angelou' },
        { title: "You didn’t come this far to only come this far.", author: 'Unknown' },
        { title: "I never dreamed about success. I worked for it.", author: 'Estee Lauder' },
        { title: "I got a problem with spendin’ before I get it.", author: 'Kanye' },
        { title: "Money can’t buy happiness but it certainly is a stress reliever.", author: 'Besa Kosova' },
        { title: "The life you envy is just a hustle away from the life you have.", author: 'Unknown' },
        { title: "The three most romantic words: I made dinner.", author: 'Unknown' },
        { title: "I don’t dance now, I make money moves.", author: 'Cardi B' },
        { title: "I’m gonna be on a budget until the day I die.", author: 'Cardi B' },
        { title: "If you stop at general math, you're only going to make general math money.", author: 'Snoop Dogg' },
        { title: "If they don’t have cookies in the cookie jar, they can’t eat cookies.", author: 'Suze Orman' },
        { title: "I try to treat all the money I’m making like it’s the last time I’ll make it.", author: 'Eminem' },
        { title: "The hardest thing in the world to understand is income tax.", author: 'Albert Einstein' },
        { title: "If you think nobody cares if you’re alive, try missing a couple of car payments.", author: 'Earl Wilson' },
        { title: "The heart is an organ of fire.", author: 'The English Patient' },
        { title: "Lots of people want to ride with you in the limo. Find someone who’ll help you catch the bus.", author: 'Oprah' },
        { title: "To be brave is to love someone unconditionally without expecting anything in return.", author: 'Madonna' },
        { title: "In the end, the love you take is equal to the love you make.", author: 'The Beatles' },
        { title: "A simple 'I love you' means more than money.", author: 'Frank Sinatra' },
        { title: "The greatest thing you’ll ever learn is just to love and be loved in return.", author: 'Moulin Rouge' },
        { title: "If you love someone, you say it right then, out loud.", author: 'My Best Friend’s Wedding' },
        { title: "There’s nothing better than a good person. They can change your whole day or your whole life.", author: 'Chance the Rapper' },
        { title: "Sometimes I feel like saying ‘I love you’ isn’t strong enough to express how much ‘I Love You’.", author: 'Kanye' },
        { title: "I’ll never finish falling in love with you.", author: 'Unknown' },
        { title: "Even on your bad days, I’d still want to be with you.", author: 'Kendrick Lamar' },
        { title: "I heart emoji you so much.", author: 'Tyler the Creator' },
        { title: "I’m not gonna lie, I love me so much right now.", author: 'Kanye' },
        { title: "You be my glass of wine and I'll be your shot of whiskey.", author: 'Blake Shelton' },
        { title: "There’s so much I want to say but nah.", author: 'Post Malone' }
      ].map{|q| OpenStruct.new(q) }
    end
  end
end