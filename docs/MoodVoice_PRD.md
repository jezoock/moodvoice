# Product Requirements Document (PRD): MoodVoice (Enriched Version)

**Project Name:** MoodVoice  
**Version:** 1.1  
**Status:** Working Document  
**Date:** January 27, 2026  

---

## 1. Vision and Executive Summary

MoodVoice is a next-generation mobile application dedicated to emotional well-being. Its concept is based on the use of artificial intelligence to decode non-verbal signals from the human voice. Unlike traditional wellness applications that require manual input, MoodVoice simplifies the interaction: the user speaks naturally, and the application identifies their emotional state to offer holistic support. The ultimate goal is to provide a digital companion capable of understanding the user beyond words, transforming every vocal interaction into an opportunity for emotional regulation through nutrition, movement, and entertainment.

## 2. Strategic Objectives

The application aims to offer a multidimensional response to the user's emotional state. The main objectives are divided into three major areas:
*   **Holistic Analysis:** Go beyond simple detection to offer concrete solutions in all aspects of daily life.
*   **Contextual Relevance:** Adapt recommendations (meals, exercise, leisure) so that they act as biological and psychological regulators.
*   **Engaging Experience:** Use games and multimedia content to facilitate the transition to a desired emotional state.

## 3. Mood-Based Recommendation Matrix

The following table is the core of the application's recommendation engine. It defines the types of content and activities suggested for each detected emotional state.

| Detected Mood | Physical Exercise | Nutrition (Meal/Snack) | Content (Video/Reading) | Leisure Activity / Video Game |
| :--- | :--- | :--- | :--- | :--- |
| **Stress / Anxiety** | Gentle yoga, stretching, mindful walking. | Chamomile tea, dark chocolate, almonds (magnesium). | ASMR videos, poetry, mindfulness essays. | *Stardew Valley*, puzzles, therapeutic coloring. |
| **Sadness** | Nature walk, slow swimming. | Bananas (tryptophan), oatmeal, nuts. | "Feel-good" comedies, inspiring adventure novels. | *Animal Crossing*, cooperative board games. |
| **Anger / Frustration** | HIIT, boxing, fast running. | Crunchy foods (apples, carrots), cold water. | Sports documentaries, gripping thrillers. | Rhythm games (*Beat Saber*), action games for venting. |
| **Fatigue / Exhaustion** | Bed stretches, deep breathing. | Eggs, lentils (iron), red berries (antioxidants). | Calm podcasts, short stories, landscape videos. | Simple puzzle games, solitaire, virtual gardening. |
| **Joy / Energy** | Dancing, team sports, weight training. | Vitamin smoothie, colorful salad, grilled fish. | Stand-up shows, success biographies. | *Mario Kart*, party games, music creation. |
| **Calm / Neutral** | Pilates, Tai Chi. | Greek yogurt, green tea, balanced Mediterranean meal. | Cultural reports, classic literature. | *Minecraft* (creative mode), chess, drawing. |

## 4. Recommendation Engine Architecture

The recommendation system relies on a dynamic content database, classified by "emotional vectors."

| Component | Description |
| :--- | :--- |
| **Content Database** | A catalog of videos (YouTube API), books (Google Books API), and games (IGDB API) tagged by mood. |
| **Nutrition Module** | Suggestions for simple recipes based on neurochemical needs (e.g., boosting serotonin or lowering cortisol). |
| **Fitness Integration** | Connection with applications like Strava or Apple Health to suggest sessions adapted to the current energy level. |
| **Transition Logic** | If the user is "Sad," the engine suggests content to gradually transition them towards "Calm" then "Joy." |

## 5. User Experience (UX) and Design

The recommendation interface is presented in the form of personalized "Action Cards." Each card proposes an immediate activity with an estimated time (e.g., "5 min of breathing" or "20 min of cooking"). The visual design uses micro-interactions to make navigation fluid:
*   **Immersion Mode:** When reading or viewing, the interface fades to give way to the content.
*   **Emotional Feedback:** After each activity, the user can indicate whether their mood has improved, allowing future suggestions to be refined via machine learning.

## 6. Additional Technical Specifications

To support these new features, the technical stack is supplemented by:
*   **Content APIs:** YouTube Data API, Spotify API, Spoonacular (for recipes), IGDB (for video games).
*   **Local Storage:** Caching of recommendations for partial offline access.
*   **Collaborative Filtering Algorithm:** To suggest activities enjoyed by users with similar emotional profiles.

## 7. Updated Roadmap

1.  **Phase 1 (MVP+):** Integration of basic recommendations (Playlists + Textual Advice).
2.  **Phase 2 (Enrichment):** Addition of Nutrition, Exercise, and Multimedia Content Modules (Videos/Books).
3.  **Phase 3 (Intelligence):** Advanced personalization based on the success history of the proposed activities.

---

