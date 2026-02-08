## Introduction

When you eat at cafeteria right, you will always see that "[ipad kid](https://en.wikipedia.org/wiki/IPad_kid)" watching videos while eating. 

Parent give them device for it because: Kid will annoy them if they dont give them tablet to chill

The problem is:
1. Overstimulated content: Youtube videos like cocomelon are known for [overstimulating](https://www.reddit.com/r/Parenting/comments/rh62oq/cocomelon_is_overstimulating/). Overstimulating are known for having negative consequences to the child. 
2. Passive Learning: They are usually consuming the media via videos. Which is passive and it wasted precious time for active learning for early child development.
3. Lack localized content: Youtube videos usually recommended global content, which is dominant in western value. I live in Malaysia, they are limited content about us, around us. you rarely see child content that talk about kopitiams or mamak.
4. Technoference: Usually the parents are already tired after work, they want to rest by watching videos or playing with their phone. Child are excited to see parents and want to share something but parent usually respond that passively. Child will get upset and play with themselves, making the relationship farther.

Jambat is an android-focused EduTech app focusing on parent-child interaction. This app have:
1. Engineered content with less overstimulated content in color, and sound.
2. Include interactive active and passive content for kids 
3. Personalized content based on parent's preference and location to help kids relate their surrounding instead of distant culture.
4. Parent know what the kids learn throughout the day via app, have soft lock feature by muting the device and giving topic for parent to talk with their kids, giving themselve a great interaction moment.

---

## Technical
1. Login module
- The app will have both "login as parent" and "login as child"
- Parent can assign a "profile" for their kids and bind with parent's google account
- Refer to "youtube kids" login mechanism 

2. Chatbot module
- App asks parent their preference like: country, mother tongue, values
- App records the preference 
- AI refer it and say "so you are ... we help your child learn their surrounding by providing ..."
- Since got the preference already, the app can straight generate the content for demo, for parent to preview. 
- Parent can refine the preference anytime
- parents also can state their predefined trip to chatbot. but it wont be stored persistent (got date)  
3. Location module
- Usually the app generate the content based on parent's preference. 
- Location module help generate more personalized content for child when they eat out.
- For example, when the app finds that the child are at kopitiam, the app generates the content about kopitiam, which help kids relate to their surrounding while playing in the app.
- If not at restaurant then dont activate this. 

4. Content generation module
- We have defined 4 interaction session for kids: Storybook, Puzzle, Draw and Guess, Waldo
- Based on parents preference and device location (optional), the module generates the images and text around these sessions
- Stores it

5. Gaming module
- The module retrieves the asset and fit into defined interaction session for kids.
- While the child is interacting with the session, raw metrics will be recorded and stored in firestore

6. Summary module
- The module retrieves the raw metrics and course content to generate a summary for parents to let them know what kids did today. 
- Have a kids dashboard to see what they are good in. 

7. Interaction module
- When parent clicks it, the app show what you can talk to kid with, using the raw metrics and course they played today. 
- Parent proceeds, the app will enable do not disturb for 15 minutes.

The system serves a human-in-the-loop that uses parents preference -> content <-> raw metrics -> feedback 