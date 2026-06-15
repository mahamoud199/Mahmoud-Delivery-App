import re

with open('lib/models/database_helper.dart', 'r', encoding='utf-8') as f:
    content = f.read()

content = content.replace('mahmoud_delivery_v10.db', 'mahmoud_delivery_v11.db')
content = content.replace('// v10: hashed passwords', '// v11: local images')

content = content.replace("'image_url': 'https://images.unsplash.com/photo-1555396273-367ea4eb4db5?auto=format&fit=crop&w=600&q=80'", "'image_url': 'assets/images/fast_food.png'")
content = content.replace("'image_url': 'https://images.unsplash.com/photo-1529144415895-6aaf8be872fb?auto=format&fit=crop&w=600&q=80'", "'image_url': 'assets/images/shawarma.png'")
content = content.replace("'image_url': 'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=600&q=80'", "'image_url': 'assets/images/pizza.png'")
content = content.replace("'image_url': 'https://images.unsplash.com/photo-1578985545062-69928b1d9587?auto=format&fit=crop&w=600&q=80'", "'image_url': 'assets/images/sweets.png'")
content = content.replace("'image_url': 'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=600&q=80'", "'image_url': 'assets/images/seafood.png'")

content = re.sub(r"'restaurant_id': 'res_1',.*?image_url': 'https://.*?unsplash.*?'", lambda m: m.group(0).split("'image_url'")[0] + "'image_url': 'assets/images/fast_food.png'", content)
content = re.sub(r"'restaurant_id': 'res_2',.*?image_url': 'https://.*?unsplash.*?'", lambda m: m.group(0).split("'image_url'")[0] + "'image_url': 'assets/images/shawarma.png'", content)
content = re.sub(r"'restaurant_id': 'res_3',.*?image_url': 'https://.*?unsplash.*?'", lambda m: m.group(0).split("'image_url'")[0] + "'image_url': 'assets/images/pizza.png'", content)
content = re.sub(r"'restaurant_id': 'res_4',.*?image_url': 'https://.*?unsplash.*?'", lambda m: m.group(0).split("'image_url'")[0] + "'image_url': 'assets/images/sweets.png'", content)
content = re.sub(r"'restaurant_id': 'res_5',.*?image_url': 'https://.*?unsplash.*?'", lambda m: m.group(0).split("'image_url'")[0] + "'image_url': 'assets/images/seafood.png'", content)

content = content.replace("'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=500&q=60'", "'assets/images/fast_food.png'")
content = content.replace("'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=500&q=60'", "'assets/images/pizza.png'")
content = content.replace("'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=500&q=60'", "'assets/images/shawarma.png'")
content = content.replace("'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=500&q=60'", "'assets/images/sweets.png'")
content = content.replace("'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=500&q=60'", "'assets/images/seafood.png'")
content = content.replace("'https://images.unsplash.com/photo-1414235077428-33898bd122b1?auto=format&fit=crop&w=500&q=60'", "'assets/images/fast_food.png'")

content = re.sub(r"image_url': 'https://.*?unsplash.*?'", "image_url': 'assets/images/fast_food.png'", content)

with open('lib/models/database_helper.dart', 'w', encoding='utf-8') as f:
    f.write(content)
