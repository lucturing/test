class Quote
  def self.rand
    all.sample
  end

  def self.all
    [
      { title: 'You had me at Hello', author: 'Jerry Maguire' },
      { title: "It's like the whole universe existed just to bring us together.", author: 'Serendipity' },
      { title: 'We love the things we love for what they are', author: 'Robert Frost' },
      { title: 'I love you because the entire universe conspired to help me find you', author: 'The Alchemist' },
      { title: 'We loved with a love that was more than love', author: 'Edgar Allen Poe' },
      { title: 'In the end, the love you take is equal to the love you make', author: 'Paul McCartney' },
      { title: 'One love, one heart, one destiny', author: 'Robert Marley' },
      { title: 'I love you like a fat kid loves cake!', author: '50 Cent' },
      { title: 'There is always some madness in love', author: 'Friedrich Nietzsche' },
      { title: 'Love is a friendship set to music', author: 'Joseph Campbell' },
      { title: 'We accept the love we think we deserve.', author: 'The Perks of Being a Wallflower' },
      { title: 'The only thing worse than a boy who hates you: a boy that loves you.', author: 'The Book Thief' },
      { title: 'I got my mind on my money and money on my mind.', author: 'Snoop Dogg' },
      { title: "Even if you were broke, my love don't cost a thing.", author: 'J Lo.' },
      { title: 'Love conquers all things except poverty and toothache.', author: 'Mae West' },
      { title: 'A real relationship is two imperfect people unwilling to give up on each other.', author: 'Unknown' },
      { title: 'I wish friends-with-benefits meant your friends paid your bills.', author: 'The Skimm' },
      { title: 'But I need access to more money to bring beautiful ideas to the world.', author: 'Kanye' },
      { title: "She couldn't afford a car so she named her daughter Alexis.", author: 'Kanye' },
      { title: 'My total net worth is $500 and a microwave.', author: 'Overheard NYC' },
      { title: 'What we fear doing most is usually what we most need to do.', author: 'Tim Ferriss' },
      { title: "Don't let making a living prevent you from making a life.", author: 'John Wooden' },
      { title: "A nickel ain't worth a dime anymore.", author: 'Yogi Berra' },
      { title: 'Money is a terrible master but an excellent servant.', author: 'P.T. Barnum' },
      { title: 'It takes as much energy to wish as it does to plan.', author: 'Eleanor Roosevelt' },
      { title: "Cocaine is God's way of saying you're making too much money.", author: 'Robin Williams' },
      { title: 'My formula for success is rise early, work late and strike oil.', author: 'JP Getty' },
      { title: 'Bills travel through the mail at twice the speed of checks.', author: 'Steven Wright' },
      { title: 'My mission in life is not merely to survive but to thrive.', author: 'Maya Angelou' },
      { title: "You didn't come this far to only come this far.", author: 'Unknown' },
      { title: "Paid rent so don't ask me to go out coz I'm in the crib getting my money's worth.", author: 'ChyDollaSign' },
      { title: 'I never dreamed about success. I worked for it.', author: 'Estee Lauder' },
      { title: "I got a problem with spendin' before I get it.", author: 'Kanye' },
      { title: "Money can't buy happiness but it certainly is a stress reliever.", author: 'Besa Kosova' },
      { title: 'The life you envy is just a hustle away from the life you have.', author: 'Unknown' },
      { title: 'The three most romantic words: I made dinner.', author: 'Unknown' },
      { title: "I don't dance now, I make money moves.", author: 'Cardi B' },
      { title: "I'm gonna be on a budget until the day I die.", author: 'Cardi B' },
      { title: "If you stop at general math, you're only going to make general math money.", author: 'Snoop Dogg' },
      { title: "If they don't have cookies in the cookie jar, they can't eat cookies.", author: 'Suze Orman' },
      { title: "I try to treat all the money I'm making like it's the last time I'll make it.", author: 'Eminem' },
      { title: 'The hardest thing in the world to understand is income tax.', author: 'Albert Einstein' },
      { title: "If you think nobody cares if you're alive, try missing a couple of car payments.", author: 'Earl Wilson' }
    ].map{|q| OpenStruct.new(q) }
  end
end