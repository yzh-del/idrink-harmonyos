export class Product {
  id: number;
  categoryId: number;
  name: string;
  desc: string;
  price: number;
  image: ResourceStr | string; // 支持网络图片URL字符串
  tags: string[];

  constructor(id: number, categoryId: number, name: string, desc: string, price: number, image: ResourceStr | string,
    tags: string[] = []) {
    this.id = id;
    this.categoryId = categoryId;
    this.name = name;
    this.desc = desc;
    this.price = price;
    this.image = image;
    this.tags = tags;
  }
}

export class CartItem {
  product: Product;
  quantity: number;
  totalPrice: number;
  toppings: string[];

  constructor(product: Product, quantity: number, totalPrice: number, toppings: string[]) {
    this.product = product;
    this.quantity = quantity;
    this.totalPrice = totalPrice;
    this.toppings = toppings;
  }
}

export class Category {
  id: number;
  name: string;

  constructor(id: number, name: string) {
    this.id = id;
    this.name = name;
  }
}

export class StoreInfo {
  id: number;
  name: string;
  distance: string;
  address: string;
  phone: string;

  constructor(id: number, name: string, distance: string, address: string = '', phone: string = '') {
    this.id = id;
    this.name = name;
    this.distance = distance;
    this.address = address;
    this.phone = phone;
  }
}

export interface OrderItem {
  product: Product;
  quantity: number;
}

export interface Order {
  id: string;
  date: string;
  items: OrderItem[];
  total: number;
  status: string;
  type: string;
  address: string;
}

export const CATEGORIES: Category[] = [
  new Category(0, "应季新品"),
  new Category(1, "吾家必喝"),
  new Category(2, "经典奶茶"),
  new Category(3, "小零食"),
  new Category(4, "鲜香果茶")
];

// 兜底数据，实际将从服务器获取
export const PRODUCTS: Product[] = [
  new Product(101, 0, "云南·米布豆乳酪", "【云南米布+潮汕风味单丛茶+奶盖...】", 12, $r('app.media.startIcon'), ["第二杯半价"]),
];

export class User {
  id: string;
  phone: string;
  name: string;
  level: string;
  points: number;
  balance: number;
  birthday?: string; // 生日，格式：YYYY-MM-DD
  gender?: string; // 性别：男、女、保密
  avatar?: string; // 头像URL

  constructor(
    id: string, 
    phone: string, 
    name: string, 
    level: string, 
    points: number, 
    balance: number,
    birthday?: string,
    gender?: string,
    avatar?: string
  ) {
    this.id = id;
    this.phone = phone;
    this.name = name;
    this.level = level;
    this.points = points;
    this.balance = balance;
    this.birthday = birthday;
    this.gender = gender;
    this.avatar = avatar;
  }
}