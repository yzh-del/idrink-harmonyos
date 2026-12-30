import { router, promptAction } from '@kit.ArkUI';
import { Product } from '../model/ProductModel';
import { HttpUtil } from '../utils/HttpUtil';
import { ImageUtil } from '../utils/ImageUtil';

// 定义后端返回数据的接口
interface RawProduct {
  id: number;
  categoryId: number;
  name: string;
  desc: string;
  price: number;
  image?: string;
  tags?: string[];
}

@Entry
@Component
export struct SearchPage {
  @State searchKeyword: string = '';
  @State searchResults: Product[] = [];
  @State recommendedProducts: Product[] = []; // 推荐商品
  @State isSearching: boolean = false;
  @State hasSearched: boolean = false;
  @State historyKeywords: string[] = [];
  @State showSuggestions: boolean = false; // 是否显示搜索建议
  @State suggestionKeywords: string[] = []; // 搜索建议关键词
  private searchTimer: number = -1; // 防抖定时器

  aboutToAppear() {
    // 加载搜索历史
    this.loadSearchHistory();
  }

  loadSearchHistory() {
    // 从本地存储加载搜索历史（最多10条）
    // 这里简化处理，实际可以使用 Preferences 或数据库
    const history = AppStorage.get<string[]>('searchHistory') || [];
    this.historyKeywords = history.slice(0, 10);
  }

  saveSearchHistory(keyword: string) {
    if (!keyword || keyword.trim() === '') return;
    
    const trimmedKeyword = keyword.trim();
    let history = AppStorage.get<string[]>('searchHistory') || [];
    
    // 移除重复项
    history = history.filter((k: string) => k !== trimmedKeyword);
    
    // 添加到开头
    history.unshift(trimmedKeyword);
    
    // 只保留最近10条
    history = history.slice(0, 10);
    
    AppStorage.setOrCreate('searchHistory', history);
    this.historyKeywords = history;
  }

  // 生成搜索建议关键词（基于热门搜索和历史）
  generateSuggestions(keyword: string) {
    if (!keyword || keyword.trim() === '') {
      this.suggestionKeywords = [];
      return;
    }

    const trimmedKeyword = keyword.trim().toLowerCase();
    const suggestions: string[] = [];
    
    // 基于历史搜索生成建议
    this.historyKeywords.forEach((history: string) => {
      if (history.toLowerCase().includes(trimmedKeyword) && !suggestions.includes(history)) {
        suggestions.push(history);
      }
    });

    // 基于热门关键词生成建议
    const hotKeywords = ['奶茶', '果茶', '新品', '热销', '推荐', '经典', '芝士', '珍珠', '布丁', '芋圆'];
    hotKeywords.forEach((hot: string) => {
      if (hot.includes(trimmedKeyword) || trimmedKeyword.includes(hot)) {
        if (!suggestions.includes(hot)) {
          suggestions.push(hot);
        }
      }
    });

    // 如果关键词是部分匹配，生成完整建议
    if (trimmedKeyword.length >= 1) {
      ['奶茶', '果茶', '新品'].forEach((word: string) => {
        if (word.startsWith(trimmedKeyword) && !suggestions.includes(word)) {
          suggestions.unshift(word); // 优先显示
        }
      });
    }

    this.suggestionKeywords = suggestions.slice(0, 5); // 最多显示5个建议
  }

  async performSearch(keyword: string) {
    if (!keyword || keyword.trim() === '') {
      this.searchResults = [];
      this.recommendedProducts = [];
      this.hasSearched = false;
      this.showSuggestions = false;
      return;
    }

    const trimmedKeyword = keyword.trim();
    console.info('[SearchPage] 开始搜索，关键词:', trimmedKeyword);
    
    this.isSearching = true;
    this.hasSearched = true;
    this.showSuggestions = false; // 搜索时隐藏建议
    
    try {
      const searchUrl = `/search?keyword=${encodeURIComponent(trimmedKeyword)}`;
      console.info('[SearchPage] 搜索URL:', searchUrl);
      
      const res = await HttpUtil.get(searchUrl);
      console.info('[SearchPage] 搜索响应:', res ? '有数据' : '无数据');
      
      if (res && (res as Record<string, Object>).success) {
        const data = res as Record<string, Object>;
        const rawProducts = data.data as RawProduct[];
        const rawRecommendations = data.recommendations as RawProduct[] || [];
        
        console.info('[SearchPage] 找到商品数量:', rawProducts ? rawProducts.length : 0);
        console.info('[SearchPage] 推荐商品数量:', rawRecommendations ? rawRecommendations.length : 0);
        
        if (rawProducts && Array.isArray(rawProducts)) {
          this.searchResults = rawProducts.map((p: RawProduct) => {
            // 根据商品ID或图片名称获取本地图片资源
            const imageResource = p.image 
              ? ImageUtil.getImageByName(p.image)
              : ImageUtil.getProductImage(p.id);
            
            return new Product(
              p.id,
              p.categoryId,
              p.name,
              p.desc,
              p.price,
              imageResource,
              p.tags || []
            );
          });
        } else {
          this.searchResults = [];
        }

        // 处理推荐商品
        if (rawRecommendations && Array.isArray(rawRecommendations)) {
          this.recommendedProducts = rawRecommendations.map((p: RawProduct) => {
            // 根据商品ID或图片名称获取本地图片资源
            const imageResource = p.image 
              ? ImageUtil.getImageByName(p.image)
              : ImageUtil.getProductImage(p.id);
            
            return new Product(
              p.id,
              p.categoryId,
              p.name,
              p.desc,
              p.price,
              imageResource,
              p.tags || []
            );
          });
        } else {
          this.recommendedProducts = [];
        }
          
        console.info('[SearchPage] 搜索结果处理完成，共', this.searchResults.length, '个商品');
        console.info('[SearchPage] 推荐商品处理完成，共', this.recommendedProducts.length, '个商品');
          
        // 保存搜索历史
        this.saveSearchHistory(trimmedKeyword);
      } else {
        console.warn('[SearchPage] 搜索失败，响应:', res);
        this.searchResults = [];
        this.recommendedProducts = [];
        const errorMsg = res && (res as Record<string, Object>).error 
          ? String((res as Record<string, Object>).error) 
          : '搜索失败，请重试';
        promptAction.showToast({ message: errorMsg });
      }
    } catch (e) {
      console.error('[SearchPage] 搜索异常:', JSON.stringify(e));
      this.searchResults = [];
      this.recommendedProducts = [];
      promptAction.showToast({ message: '网络异常，请检查网络连接' });
    } finally {
      this.isSearching = false;
    }
  }

  onSearchInputChange(value: string) {
    this.searchKeyword = value;
    
    // 清除之前的定时器
    if (this.searchTimer >= 0) {
      clearTimeout(this.searchTimer);
    }
    
    if (value.trim() === '') {
      this.searchResults = [];
      this.recommendedProducts = [];
      this.hasSearched = false;
      this.showSuggestions = false;
      this.suggestionKeywords = [];
    } else {
      // 显示搜索建议
      this.showSuggestions = true;
      this.generateSuggestions(value);
      
      // 防抖：输入停止500ms后才执行搜索（可选，如果不想实时搜索可以注释掉）
      // this.searchTimer = setTimeout(() => {
      //   if (value.trim().length >= 2) { // 至少2个字符才搜索
      //     this.performSearch(value);
      //   }
      // }, 500) as unknown as number;
    }
  }

  onSearchSubmit() {
    if (this.searchKeyword.trim() === '') {
      promptAction.showToast({ message: '请输入搜索关键词' });
      return;
    }
    this.performSearch(this.searchKeyword);
  }

  clearSearchHistory() {
    AppStorage.setOrCreate('searchHistory', []);
    this.historyKeywords = [];
  }

  deleteHistoryItem(keyword: string) {
    let history = AppStorage.get<string[]>('searchHistory') || [];
    history = history.filter((k: string) => k !== keyword);
    AppStorage.setOrCreate('searchHistory', history);
    this.historyKeywords = history;
  }

  build() {
    Column() {
      // 搜索栏
      Row() {
        // 返回按钮 - 使用箭头图标
        Row() {
          Text('←')
            .fontSize(24)
            .fontColor('#333')
            .fontWeight(FontWeight.Bold)
        }
        .width(40)
        .height(40)
        .justifyContent(FlexAlign.Center)
        .margin({ left: 8 })
        .onClick(() => {
          router.back();
        })

        Row() {
          Image($r('app.media.foreground'))
            .width(16)
            .height(16)
            .opacity(0.5)
          
          TextInput({ placeholder: '搜索商品、品牌', text: this.searchKeyword })
            .layoutWeight(1)
            .margin({ left: 8 })
            .fontSize(14)
            .onChange((value: string) => {
              this.onSearchInputChange(value);
            })
            .onSubmit(() => {
              this.onSearchSubmit();
            })
            .onFocus(() => {
              // 获得焦点时，如果有输入内容，显示建议
              if (this.searchKeyword.trim().length > 0 && !this.hasSearched) {
                this.showSuggestions = true;
                this.generateSuggestions(this.searchKeyword);
              }
            })
        }
        .layoutWeight(1)
        .height(36)
        .backgroundColor('#F5F5F5')
        .borderRadius(18)
        .padding({ left: 12, right: 12 })
        .margin({ left: 10 })

        if (this.searchKeyword.length > 0) {
          Text('搜索')
            .fontSize(14)
            .fontColor('#C19D65')
            .margin({ left: 10, right: 15 })
            .onClick(() => {
              this.onSearchSubmit();
            })
        }
      }
      .width('100%')
      .height(56)
      .backgroundColor(Color.White)
      .alignItems(VerticalAlign.Center)
      .shadow({ radius: 2, color: 'rgba(0,0,0,0.05)' })

      // 内容区域
      if (this.isSearching) {
        // 加载中
        Column() {
          Image(ImageUtil.getLoadingImage())
            .width(60)
            .height(60)
          Text('搜索中...')
            .fontSize(14)
            .fontColor('#999')
            .margin({ top: 15 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (this.showSuggestions && this.suggestionKeywords.length > 0 && !this.hasSearched) {
        // 显示搜索建议
        Scroll() {
          Column() {
            Row() {
              Text('搜索建议')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
            }
            .width('100%')
            .padding({ left: 15, right: 15, top: 15, bottom: 10 })

            Column() {
              ForEach(this.suggestionKeywords, (keyword: string) => {
                Row() {
                  Image($r('app.media.foreground'))
                    .width(16)
                    .height(16)
                    .opacity(0.4)
                    .margin({ right: 10 })
                  Text(keyword)
                    .fontSize(14)
                    .fontColor('#333')
                  Blank()
                }
                .width('100%')
                .height(44)
                .padding({ left: 15, right: 15 })
                .backgroundColor(Color.White)
                .onClick(() => {
                  this.searchKeyword = keyword;
                  this.performSearch(keyword);
                })
              }, (keyword: string) => keyword)
            }
            .width('100%')
            .backgroundColor('#F5F5F5')
          }
          .width('100%')
        }
        .layoutWeight(1)
      } else if (this.hasSearched) {
        // 搜索结果
        Scroll() {
          Column() {
            if (this.searchResults.length > 0) {
              // 搜索结果标题
              Row() {
                Text(`找到 ${this.searchResults.length} 个相关商品`)
                  .fontSize(14)
                  .fontColor('#666')
              }
              .width('100%')
              .padding({ left: 15, right: 15, top: 15, bottom: 10 })

              // 搜索结果列表
              Column() {
                ForEach(this.searchResults, (product: Product) => {
                  this.ProductItem(product)
                }, (product: Product) => product.id.toString())
              }
              .width('100%')
              .padding({ left: 15, right: 15 })
            } else {
              // 无搜索结果
              Column() {
                Image(ImageUtil.getLoadingImage())
                  .width(80)
                  .height(80)
                  .opacity(0.5)
                Text('未找到相关商品')
                  .fontSize(16)
                  .fontColor('#999')
                  .margin({ top: 20 })
                Text('试试其他关键词吧')
                  .fontSize(14)
                  .fontColor('#CCC')
                  .margin({ top: 8 })
              }
              .width('100%')
              .padding({ top: 60 })
              .justifyContent(FlexAlign.Center)
            }

            // 推荐商品区域
            if (this.recommendedProducts.length > 0) {
              Row() {
                Text('为您推荐')
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
              }
              .width('100%')
              .padding({ left: 15, right: 15, top: 25, bottom: 10 })

              Column() {
                ForEach(this.recommendedProducts, (product: Product) => {
                  this.ProductItem(product)
                }, (product: Product) => product.id.toString())
              }
              .width('100%')
              .padding({ left: 15, right: 15 })
            }
          }
          .width('100%')
        }
        .layoutWeight(1)
      } else {
        // 搜索历史和热门搜索
        Scroll() {
          Column() {
            // 搜索历史
            if (this.historyKeywords.length > 0) {
              Row() {
                Text('搜索历史')
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                Blank()
                Text('清空')
                  .fontSize(12)
                  .fontColor('#999')
                  .onClick(() => {
                    this.clearSearchHistory();
                  })
              }
              .width('100%')
              .padding({ left: 15, right: 15, top: 15, bottom: 10 })

              Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
                ForEach(this.historyKeywords, (keyword: string) => {
                  Row() {
                    Text(keyword)
                      .fontSize(13)
                      .fontColor('#333')
                    Image($r('app.media.foreground'))
                      .width(12)
                      .height(12)
                      .margin({ left: 5 })
                      .opacity(0.5)
                      .onClick(() => {
                        this.deleteHistoryItem(keyword);
                      })
                  }
                  .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                  .backgroundColor('#F5F5F5')
                  .borderRadius(16)
                  .margin({ right: 8, bottom: 8 })
                  .onClick(() => {
                    this.searchKeyword = keyword;
                    this.performSearch(keyword);
                  })
                }, (keyword: string) => keyword)
              }
              .width('100%')
              .padding({ left: 15, right: 15 })
              .margin({ bottom: 25 })
            }

            // 热门搜索（可以配置）
            Row() {
              Text('热门搜索')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
            }
            .width('100%')
            .padding({ left: 15, right: 15, bottom: 10 })

            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
              this.HotKeywordItem('奶茶')
              this.HotKeywordItem('果茶')
              this.HotKeywordItem('新品')
              this.HotKeywordItem('热销')
              this.HotKeywordItem('推荐')
            }
            .width('100%')
            .padding({ left: 15, right: 15 })
          }
          .width('100%')
        }
        .layoutWeight(1)
      }
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 180,
      colors: [['#FFF8F0', 0.0], ['#FFE8E8', 0.5], ['#FFF5E6', 1.0]]
    })
  }

  @Builder
  ProductItem(product: Product) {
    Row() {
      Image(product.image)
        .width(100)
        .height(100)
        .borderRadius(8)
        .objectFit(ImageFit.Cover)
        .backgroundColor('#EEE')
        .alt($r('app.media.startIcon'))
        .onError(() => {
          console.error(`[SearchPage] 图片加载失败: 商品ID ${product.id}, 图片资源: ${product.image}`);
        })

      Column() {
        Text(product.name)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ bottom: 6 })

        Text(product.desc)
          .fontSize(12)
          .fontColor('#999')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ bottom: 8 })

        Row() {
          Text(`¥${product.price}`)
            .fontSize(18)
            .fontColor('#E53E3E')
            .fontWeight(FontWeight.Bold)
          
          Blank()
          
          if (product.tags && product.tags.length > 0) {
            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.End }) {
              ForEach(product.tags.slice(0, 2), (tag: string) => {
                Text(tag)
                  .fontSize(10)
                  .fontColor('#C19D65')
                  .border({ width: 1, color: '#C19D65' })
                  .borderRadius(2)
                  .padding({ left: 4, right: 4, top: 2, bottom: 2 })
                  .margin({ left: 4 })
              }, (tag: string) => tag)
            }
          }
        }
        .width('100%')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 12 })
      .justifyContent(FlexAlign.SpaceBetween)
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Color.White)
    .borderRadius(12)
    .shadow({ radius: 3, color: 'rgba(0,0,0,0.05)' })
    .margin({ bottom: 10 })
    .onClick(() => {
      // 跳转到商品详情或点单页面
      router.pushUrl({
        url: 'pages/MenuPage',
        params: { productId: product.id }
      }).then(() => {
        // 切换到点单Tab
        AppStorage.setOrCreate('CurrentTabIndex', 1);
      }).catch((err: Error) => {
        console.error('跳转失败:', JSON.stringify(err));
      });
    })
  }

  @Builder
  HotKeywordItem(keyword: string) {
    Text(keyword)
      .fontSize(13)
      .fontColor('#666')
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .backgroundColor('#F5F5F5')
      .borderRadius(16)
      .margin({ right: 8, bottom: 8 })
      .onClick(() => {
        this.searchKeyword = keyword;
        this.performSearch(keyword);
      })
  }
}
